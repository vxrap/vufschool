<script setup lang="ts">
import { computed, onMounted, ref, shallowRef } from 'vue'
import { api } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { updateCurrentUser } from '@/composables/auth'
import { useForm, useLoad, useUnsavedGuard } from '@/composables/forms'
import { formatDateTime } from '@/format'
import { ROLE_LABELS } from '@/labels'
import type { User } from '@/types'

const MIN_PASSWORD = 10

const user = shallowRef<User | null>(null)
const profile = useForm({ name: '' })
const password = useForm({ current: '', next: '', confirm: '' })
const triedPassword = ref(false)

const { loading, error: loadError, run: reload } = useLoad(
  () => api.profile.get(),
  (value) => {
    user.value = value
    profile.reset({ name: value.name })
  },
)
onMounted(reload)

async function saveName() {
  const updated = await profile.submit(() => api.profile.update({ name: profile.form.value.name }), 'Имя сохранено')
  if (updated) {
    user.value = updated
    updateCurrentUser(updated)
    profile.reset({ name: updated.name })
  }
}

const nextProblem = computed(() => {
  const value = password.form.value.next
  if (!value) return triedPassword.value ? 'Введите новый пароль.' : ''
  return value.length < MIN_PASSWORD ? `Не короче ${MIN_PASSWORD} символов (сейчас ${value.length}).` : ''
})
const confirmProblem = computed(() => {
  const { next, confirm } = password.form.value
  if (!confirm) return triedPassword.value && next ? 'Повторите новый пароль.' : ''
  return confirm !== next ? 'Пароли не совпадают.' : ''
})

async function savePassword() {
  triedPassword.value = true
  const { current, next, confirm } = password.form.value
  if (!current || nextProblem.value || confirmProblem.value || !confirm) return
  const updated = await password.submit(
    () => api.profile.update({ password: next, current_password: current }),
    'Пароль изменён. Другие сеансы завершены — там нужно будет войти заново.',
  )
  if (updated) {
    triedPassword.value = false
    password.reset({ current: '', next: '', confirm: '' })
  }
}

useUnsavedGuard(() => profile.dirty.value || password.dirty.value)
</script>

<template>
  <div class="page page--narrow">
    <PageHeader title="Профиль" />

    <PageState :loading="loading" :error="loadError" @retry="reload">
      <div v-if="user" class="stack stack--lg">
        <form class="card" @submit.prevent="saveName">
          <div class="card__head">
            <div>
              <h2 class="card__title">Ваши данные</h2>
              <p class="card__sub">
                {{ user.email_address }} · {{ ROLE_LABELS[user.role] }}
                <template v-if="user.last_sign_in_at"> · последний вход {{ formatDateTime(user.last_sign_in_at) }}</template>
              </p>
            </div>
          </div>
          <TextInput
            v-model="profile.form.value.name"
            label="Имя"
            :maxlength="100"
            required
            autocomplete="name"
            hint="Видно в истории заявок рядом с вашими действиями и заметками."
            :error="profile.error('name')"
          />
          <div class="card__foot">
            <AppButton type="submit" variant="sun" icon="check" :loading="profile.saving.value" :disabled="!profile.dirty.value">
              Сохранить
            </AppButton>
          </div>
        </form>

        <form class="card" novalidate @submit.prevent="savePassword">
          <div class="card__head">
            <div>
              <h2 class="card__title">Смена пароля</h2>
              <p class="card__sub">После смены остальные устройства выйдут из админки, это — останется.</p>
            </div>
          </div>
          <input type="text" class="sr-only" autocomplete="username" :value="user.email_address" tabindex="-1" aria-hidden="true" readonly />
          <div class="stack">
            <TextInput
              v-model="password.form.value.current"
              label="Текущий пароль"
              type="password"
              revealable
              autocomplete="current-password"
              :error="password.error('current_password') || (triedPassword && !password.form.value.current ? 'Введите текущий пароль.' : '')"
            />
            <div class="grid-2">
              <TextInput
                v-model="password.form.value.next"
                label="Новый пароль"
                type="password"
                revealable
                autocomplete="new-password"
                :hint="`Не короче ${MIN_PASSWORD} символов. Удобно — фраза из нескольких слов.`"
                :error="nextProblem || password.error('password')"
              />
              <TextInput
                v-model="password.form.value.confirm"
                label="Новый пароль ещё раз"
                type="password"
                revealable
                autocomplete="new-password"
                :error="confirmProblem"
              />
            </div>
          </div>
          <div class="card__foot">
            <AppButton type="submit" variant="sun" icon="lock" :loading="password.saving.value">Сменить пароль</AppButton>
          </div>
        </form>
      </div>
    </PageState>
  </div>
</template>
