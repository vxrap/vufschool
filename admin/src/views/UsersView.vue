<script setup lang="ts">
import { computed, onMounted, ref, shallowRef } from 'vue'
import { api, errorMessage } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import AppModal from '@/components/ui/AppModal.vue'
import CopyButton from '@/components/ui/CopyButton.vue'
import EmptyState from '@/components/ui/EmptyState.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import RadioGroup from '@/components/ui/RadioGroup.vue'
import SwitchToggle from '@/components/ui/SwitchToggle.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { auth, updateCurrentUser } from '@/composables/auth'
import { confirmAction } from '@/composables/confirm'
import { useForm, useLoad, useUnsavedGuard } from '@/composables/forms'
import { toast } from '@/composables/toast'
import { formatWhen, initials } from '@/format'
import { ROLE_LABELS } from '@/labels'
import type { Role, User } from '@/types'

const MIN_PASSWORD = 10

const users = shallowRef<User[]>([])
const { loading, error: loadError, run: reload } = useLoad(
  () => api.users.list(),
  (list) => (users.value = list),
)
onMounted(reload)

const roleOptions: { value: Role; label: string; hint: string }[] = [
  { value: 'manager', label: ROLE_LABELS.manager, hint: 'Заявки и тексты сайта' },
  { value: 'admin', label: ROLE_LABELS.admin, hint: 'Всё, плюс пользователи и уведомления' },
]

/* ---------- Окно: добавить / изменить ---------- */

interface UserForm {
  email_address: string
  name: string
  role: Role
  active: boolean
  password: string
}

const BLANK: UserForm = { email_address: '', name: '', role: 'manager', active: true, password: '' }
const open = ref(false)
const editing = shallowRef<User | null>(null)
const { form, dirty, saving, reset, submit, error, errors, failure } = useForm<UserForm>(BLANK)

const isSelf = computed(() => editing.value?.id === auth.user?.id)
const passwordProblem = computed(() => {
  const value = form.value.password
  if (!value) return ''
  return value.length < MIN_PASSWORD ? `Не короче ${MIN_PASSWORD} символов (сейчас ${value.length}).` : ''
})

function openNew() {
  editing.value = null
  reset(BLANK)
  open.value = true
}

function openEdit(user: User) {
  editing.value = user
  reset({ email_address: user.email_address, name: user.name, role: user.role, active: user.active, password: '' })
  open.value = true
}

async function requestClose() {
  if (dirty.value) {
    const ok = await confirmAction({
      title: 'Закрыть без сохранения?',
      message: 'Введённые данные пропадут.',
      confirmText: 'Закрыть',
      cancelText: 'Вернуться',
      danger: true,
    })
    if (!ok) return
  }
  open.value = false
}

function generatePassword() {
  const alphabet = 'abcdefghijkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789'
  const bytes = crypto.getRandomValues(new Uint32Array(14))
  form.value.password = Array.from(bytes, (n) => alphabet[n % alphabet.length]).join('')
}

async function save() {
  if (passwordProblem.value) return
  if (!editing.value && !form.value.password) {
    errors.value = { password: ['нужен пароль для входа'] }
    return
  }
  const current = editing.value
  const saved = await submit(
    () =>
      current
        ? api.users.update(current.id, {
            name: form.value.name,
            role: form.value.role,
            active: form.value.active,
            ...(form.value.password ? { password: form.value.password } : {}),
          })
        : api.users.create({
            email_address: form.value.email_address,
            name: form.value.name,
            role: form.value.role,
            password: form.value.password,
          }),
    current ? 'Пользователь сохранён' : 'Пользователь добавлен',
  )
  // Ограничения сервера («Должен остаться хотя бы один активный администратор» и т. п.) — в окне (failure).
  if (!saved) return
  users.value = current ? users.value.map((u) => (u.id === saved.id ? saved : u)) : [...users.value, saved]
  updateCurrentUser(saved)
  reset({ ...form.value, password: '' })
  open.value = false
}

async function removeUser(user: User) {
  const ok = await confirmAction({
    title: `Удалить пользователя ${user.name || user.email_address}?`,
    message: 'Доступ в админку пропадёт сразу. Заметки и действия в заявках останутся, но без имени автора.',
    details: ['Если человек может вернуться, лучше выключить «Активен» — так история останется подписанной.'],
    confirmText: 'Удалить',
    danger: true,
  })
  if (!ok) return
  try {
    await api.users.destroy(user.id)
    users.value = users.value.filter((u) => u.id !== user.id)
    toast.success('Пользователь удалён')
  } catch (e) {
    toast.error(errorMessage(e))
  }
}

useUnsavedGuard(() => open.value && dirty.value)
</script>

<template>
  <div class="page page--narrow">
    <PageHeader title="Пользователи" sub="Кто может входить в админку. Менеджер работает с заявками и текстами, администратор — со всем.">
      <AppButton variant="sun" icon="plus" @click="openNew">Добавить</AppButton>
    </PageHeader>

    <PageState :loading="loading" :error="loadError" @retry="reload">
      <EmptyState v-if="!users.length" icon="users" title="Пользователей нет" />
      <ul v-else class="items">
        <li v-for="user in users" :key="user.id" class="item" :class="{ 'is-hidden': !user.active }">
          <span class="uavatar" aria-hidden="true">{{ initials(user.name || user.email_address) }}</span>
          <div class="item__main">
            <p class="item__title">
              {{ user.name || 'Без имени' }}
              <span v-if="user.id === auth.user?.id" class="pill">это вы</span>
            </p>
            <p class="item__sub">{{ user.email_address }}</p>
            <div class="item__tags">
              <span class="badge" :class="user.role === 'admin' ? 'badge--teal' : ''">{{ ROLE_LABELS[user.role] }}</span>
              <span v-if="!user.active" class="badge badge--danger">отключён</span>
              <span class="muted small">
                {{ user.last_sign_in_at ? `Последний вход: ${formatWhen(user.last_sign_in_at)}` : 'Ещё не входил' }}
              </span>
            </div>
          </div>
          <div class="item__tools">
            <AppButton size="sm" icon="pen" @click="openEdit(user)">Изменить</AppButton>
            <AppButton
              v-if="user.id !== auth.user?.id"
              size="sm"
              variant="danger"
              icon="trash"
              icon-only
              :label="`Удалить пользователя ${user.name || user.email_address}`"
              @click="removeUser(user)"
            />
          </div>
        </li>
      </ul>
    </PageState>

    <AppModal
      :open="open"
      :title="editing ? 'Пользователь' : 'Новый пользователь'"
      :description="editing ? editing.email_address : 'Передайте человеку почту и пароль — сменить пароль он сможет в профиле.'"
      form
      @close="requestClose"
      @submit="save"
    >
      <p v-if="failure" class="note note--danger" role="alert">
        <AppIcon name="alert" /><span>{{ failure }}</span>
      </p>
      <TextInput
        v-if="!editing"
        v-model="form.email_address"
        label="Почта (логин)"
        type="email"
        inputmode="email"
        autocomplete="off"
        :spellcheck="false"
        :maxlength="254"
        required
        :error="error('email_address')"
      />
      <TextInput v-model="form.name" label="Имя" :maxlength="100" required autocomplete="off" :error="error('name')" />
      <RadioGroup v-if="!isSelf" v-model="form.role" legend="Роль" :options="roleOptions" :error="error('role')" />
      <p v-else class="note note--plain">
        <AppIcon name="lock" />
        <span>Роль: {{ ROLE_LABELS[form.role] }}. Свою роль и доступ поменять нельзя — это защита от случайной потери прав.</span>
      </p>
      <SwitchToggle
        v-if="editing && !isSelf"
        v-model="form.active"
        label="Активен"
        hint="Отключённый пользователь сразу теряет доступ, все его сеансы завершаются."
      />
      <div class="password">
        <TextInput
          v-model="form.password"
          :label="editing ? 'Новый пароль' : 'Пароль'"
          type="password"
          revealable
          autocomplete="new-password"
          :required="!editing"
          :hint="editing ? `Оставьте пустым, чтобы не менять. Не короче ${MIN_PASSWORD} символов; смена завершит все сеансы пользователя.` : `Не короче ${MIN_PASSWORD} символов.`"
          :error="passwordProblem || error('password')"
        />
        <div class="row">
          <AppButton size="sm" variant="quiet" icon="refresh" @click="generatePassword">Придумать пароль</AppButton>
          <CopyButton v-if="form.password" :text="form.password" label="Скопировать пароль" compact />
        </div>
      </div>
      <template #footer>
        <AppButton variant="quiet" :disabled="saving" @click="requestClose">Отмена</AppButton>
        <AppButton type="submit" variant="sun" icon="check" :loading="saving">{{ editing ? 'Сохранить' : 'Добавить' }}</AppButton>
      </template>
    </AppModal>
  </div>
</template>

<style scoped>
.uavatar {
  display: grid;
  place-items: center;
  width: 44px;
  height: 44px;
  border-radius: 50%;
  background: var(--teal-50);
  color: var(--teal-2);
  font: 700 15px/1 var(--f-display);
}

.item__title {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px;
}

.password {
  display: flex;
  flex-direction: column;
  gap: 8px;
}
</style>
