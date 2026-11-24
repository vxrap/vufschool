<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { api, errorMessage } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import AppModal from '@/components/ui/AppModal.vue'
import EmptyState from '@/components/ui/EmptyState.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import ReorderButtons from '@/components/ui/ReorderButtons.vue'
import SwitchToggle from '@/components/ui/SwitchToggle.vue'
import TextArea from '@/components/ui/TextArea.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { confirmAction } from '@/composables/confirm'
import { useForm, useUnsavedGuard } from '@/composables/forms'
import { useOrderedList } from '@/composables/orderedList'
import { toast } from '@/composables/toast'
import type { FaqInput, FaqItem } from '@/types'

const TOKENS = ['{phone}', '{email}', '{price}', '{group_price}', '{duration}', '{group_size}']

const {
  items,
  loading,
  error: loadError,
  reload,
  move,
  togglePublished,
  publishing,
  replace,
  removeLocal,
  append,
} = useOrderedList({
  load: () => api.faq.list(),
  reorder: (ids) => api.faq.reorder(ids),
  setPublished: (id, published) => api.faq.update(id, { published }),
  publishedText: (item) => (item.published ? 'Вопрос показывается на сайте' : 'Вопрос скрыт с сайта'),
})

onMounted(reload)

const BLANK: FaqInput = { question: '', answer: '', published: true }
const open = ref(false)
const editingId = ref<number | null>(null)
const { form, dirty, saving, reset, submit, error, failure } = useForm<FaqInput>(BLANK)

function openNew() {
  editingId.value = null
  reset(BLANK)
  open.value = true
}

function openEdit(item: FaqItem) {
  editingId.value = item.id
  reset({ question: item.question, answer: item.answer, published: item.published })
  open.value = true
}

async function requestClose() {
  if (dirty.value) {
    const ok = await confirmAction({
      title: 'Закрыть без сохранения?',
      message: 'Изменения в вопросе пропадут.',
      confirmText: 'Закрыть',
      cancelText: 'Вернуться',
      danger: true,
    })
    if (!ok) return
  }
  open.value = false
}

async function save() {
  const id = editingId.value
  const saved = await submit(
    () => (id ? api.faq.update(id, form.value) : api.faq.create(form.value)),
    id ? 'Вопрос сохранён' : 'Вопрос добавлен',
  )
  if (!saved) return
  if (id) replace(saved)
  else append(saved)
  reset({ question: saved.question, answer: saved.answer, published: saved.published })
  open.value = false
}

async function removeItem(item: FaqItem) {
  const ok = await confirmAction({
    title: 'Удалить вопрос?',
    message: `«${item.question}» исчезнет из блока вопросов на сайте.`,
    confirmText: 'Удалить',
    danger: true,
  })
  if (!ok) return
  try {
    await api.faq.destroy(item.id)
    removeLocal(item.id)
    toast.success('Вопрос удалён')
  } catch (e) {
    toast.error(errorMessage(e))
  }
}

function excerpt(text: string): string {
  return text.length > 200 ? `${text.slice(0, 200).trimEnd()}…` : text
}

useUnsavedGuard(() => open.value && dirty.value)
</script>

<template>
  <div class="page">
    <PageHeader title="Вопросы и ответы" sub="Блок «Частые вопросы» на сайте — в этом порядке.">
      <AppButton variant="sun" icon="plus" @click="openNew">Добавить вопрос</AppButton>
    </PageHeader>

    <PageState :loading="loading" :error="loadError" @retry="reload">
      <EmptyState v-if="!items.length" icon="help" title="Вопросов пока нет" text="Добавьте ответы на то, что родители спрашивают чаще всего.">
        <AppButton variant="sun" icon="plus" @click="openNew">Добавить вопрос</AppButton>
      </EmptyState>

      <ul v-else class="items">
        <li v-for="(item, index) in items" :key="item.id" class="item item--plain" :class="{ 'is-hidden': !item.published }">
          <div class="item__main">
            <button type="button" class="faq__question" @click="openEdit(item)">{{ item.question }}</button>
            <p class="item__sub pre-line">{{ excerpt(item.answer) }}</p>
            <div v-if="!item.published" class="item__tags"><span class="pill pill--muted">скрыт</span></div>
          </div>
          <div class="item__tools">
            <SwitchToggle
              :model-value="item.published"
              label="На сайте"
              :aria-label="`Показывать на сайте: ${item.question}`"
              :busy="publishing.includes(item.id)"
              @update:model-value="togglePublished(item)"
            />
            <ReorderButtons
              :index="index"
              :count="items.length"
              :item-key="item.id"
              :label="item.question"
              @move="move(index, $event)"
            />
            <AppButton size="sm" icon="pen" @click="openEdit(item)">Изменить</AppButton>
            <AppButton
              size="sm"
              variant="danger"
              icon="trash"
              icon-only
              :label="`Удалить вопрос: ${item.question}`"
              @click="removeItem(item)"
            />
          </div>
        </li>
      </ul>
    </PageState>

    <AppModal :open="open" :title="editingId ? 'Вопрос' : 'Новый вопрос'" size="lg" form @close="requestClose" @submit="save">
      <p v-if="failure" class="note note--danger" role="alert"><AppIcon name="alert" /><span>{{ failure }}</span></p>
      <TextInput
        v-model="form.question"
        label="Вопрос"
        :maxlength="200"
        counter
        required
        placeholder="Как проходит первое занятие?"
        :error="error('question')"
      />
      <TextArea v-model="form.answer" label="Ответ" :maxlength="2000" :rows="6" required :error="error('answer')">
        <template #hint>
          Можно вставлять подстановки — на сайте они заменятся текущими значениями из настроек:
          <template v-for="(token, index) in TOKENS" :key="token"><code>{{ token }}</code>{{ index === TOKENS.length - 1 ? '' : ', ' }}</template>
          (телефон, почта, цена индивидуально и в группе, длительность занятия, размер группы).
        </template>
      </TextArea>
      <SwitchToggle v-model="form.published" label="Показывать на сайте" />
      <template #footer>
        <AppButton variant="quiet" :disabled="saving" @click="requestClose">Отмена</AppButton>
        <AppButton type="submit" variant="sun" icon="check" :loading="saving">
          {{ editingId ? 'Сохранить' : 'Добавить' }}
        </AppButton>
      </template>
    </AppModal>
  </div>
</template>

<style scoped>
.faq__question {
  display: block;
  padding: 0;
  border: 0;
  background: none;
  text-align: left;
  font-size: 16px;
  font-weight: 600;
  color: var(--ink);
  overflow-wrap: anywhere;
}

.faq__question:hover {
  color: var(--teal);
  text-decoration: underline;
  text-underline-offset: 3px;
}
</style>
