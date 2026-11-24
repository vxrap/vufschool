<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { api, errorMessage } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import AppModal from '@/components/ui/AppModal.vue'
import CheckboxInput from '@/components/ui/CheckboxInput.vue'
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
import type { Review, ReviewInput } from '@/types'

const {
  items: reviews,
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
  load: () => api.reviews.list(),
  reorder: (ids) => api.reviews.reorder(ids),
  setPublished: (id, published) => api.reviews.update(id, { published }),
  publishedText: (r) => (r.published ? `Отзыв «${r.author_name}» показывается на сайте` : `Отзыв «${r.author_name}» скрыт`),
})

onMounted(reload)

const examples = computed(() => reviews.value.filter((r) => r.published && r.example).length)
const publishedCount = computed(() => reviews.value.filter((r) => r.published).length)

/* ---------- Окно редактирования ---------- */

const BLANK: ReviewInput = { author_name: '', author_caption: '', body: '', rating: 5, example: false, published: true }
const open = ref(false)
const editingId = ref<number | null>(null)
const { form, dirty, saving, reset, submit, error, failure } = useForm<ReviewInput>(BLANK)

function inputOf(review: Review): ReviewInput {
  const { author_name, author_caption, body, rating, example, published } = review
  return { author_name, author_caption, body, rating, example, published }
}

function openNew() {
  editingId.value = null
  reset(BLANK)
  open.value = true
}

function openEdit(review: Review) {
  editingId.value = review.id
  reset(inputOf(review))
  open.value = true
}

async function requestClose() {
  if (dirty.value) {
    const ok = await confirmAction({
      title: 'Закрыть без сохранения?',
      message: 'Изменения в отзыве пропадут.',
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
    () => (id ? api.reviews.update(id, form.value) : api.reviews.create(form.value)),
    id ? 'Отзыв сохранён' : 'Отзыв добавлен',
  )
  if (!saved) return
  if (id) replace(saved)
  else append(saved)
  reset(inputOf(saved))
  open.value = false
}

async function removeReview(review: Review) {
  const ok = await confirmAction({
    title: 'Удалить отзыв?',
    message: `Отзыв «${review.author_name}» исчезнет с сайта. Восстановить его не получится.`,
    details: ['Чтобы временно убрать, достаточно выключить «На сайте».'],
    confirmText: 'Удалить',
    danger: true,
  })
  if (!ok) return
  try {
    await api.reviews.destroy(review.id)
    removeLocal(review.id)
    toast.success('Отзыв удалён')
  } catch (e) {
    toast.error(errorMessage(e))
  }
}

function excerpt(text: string): string {
  return text.length > 220 ? `${text.slice(0, 220).trimEnd()}…` : text
}

useUnsavedGuard(() => open.value && dirty.value)
</script>

<template>
  <div class="page">
    <PageHeader
      title="Отзывы"
      sub="Блок «Отзывы» на сайте в этом порядке. Если нет ни одного опубликованного отзыва, блок скрывается."
    >
      <AppButton variant="sun" icon="plus" @click="openNew">Добавить отзыв</AppButton>
    </PageHeader>

    <PageState :loading="loading" :error="loadError" @retry="reload">
      <EmptyState
        v-if="!reviews.length"
        icon="star-outline"
        title="Отзывов пока нет"
        text="Добавьте отзывы родителей — лучше настоящие, со скриншотами из мессенджера."
      >
        <AppButton variant="sun" icon="plus" @click="openNew">Добавить отзыв</AppButton>
      </EmptyState>

      <template v-else>
        <p v-if="examples" class="note note--sun list-note">
          <AppIcon name="pen" />
          <span>
            На сайте {{ examples === publishedCount ? 'только примеры' : `есть примеры (${examples})` }}: они идут с плашкой
            «пример». Замените их настоящими отзывами — тогда пункт «Реальные отзывы» в чек-листе на сводке будет выполнен.
          </span>
        </p>

        <ul class="items">
          <li v-for="(review, index) in reviews" :key="review.id" class="item item--plain" :class="{ 'is-hidden': !review.published }">
            <div class="item__main">
              <div class="review__head">
                <span class="stars" role="img" :aria-label="`Оценка: ${review.rating} из 5`">
                  <AppIcon v-for="n in 5" :key="n" name="star" :size="16" :class="{ 'is-off': n > review.rating }" />
                </span>
                <span v-if="review.example" class="tag-example">пример</span>
                <span v-if="!review.published" class="pill pill--muted">скрыт</span>
              </div>
              <p class="review__body">«{{ excerpt(review.body) }}»</p>
              <p class="item__sub">
                <b class="review__author">{{ review.author_name }}</b><template v-if="review.author_caption">, {{ review.author_caption }}</template>
              </p>
            </div>
            <div class="item__tools">
              <SwitchToggle
                :model-value="review.published"
                label="На сайте"
                :aria-label="`Показывать на сайте отзыв: ${review.author_name}`"
                :busy="publishing.includes(review.id)"
                @update:model-value="togglePublished(review)"
              />
              <ReorderButtons
                :index="index"
                :count="reviews.length"
                :item-key="review.id"
                :label="`отзыв ${review.author_name}`"
                @move="move(index, $event)"
              />
              <AppButton size="sm" icon="pen" @click="openEdit(review)">Изменить</AppButton>
              <AppButton
                size="sm"
                variant="danger"
                icon="trash"
                icon-only
                :label="`Удалить отзыв: ${review.author_name}`"
                @click="removeReview(review)"
              />
            </div>
          </li>
        </ul>
      </template>
    </PageState>

    <AppModal :open="open" :title="editingId ? 'Отзыв' : 'Новый отзыв'" form @close="requestClose" @submit="save">
      <p v-if="failure" class="note note--danger" role="alert"><AppIcon name="alert" /><span>{{ failure }}</span></p>
      <div class="grid-2">
        <TextInput
          v-model="form.author_name"
          label="Имя автора"
          :maxlength="60"
          required
          placeholder="Ольга"
          :error="error('author_name')"
        />
        <TextInput
          v-model="form.author_caption"
          label="Подпись"
          :maxlength="80"
          placeholder="мама ученика 7 класса"
          :error="error('author_caption')"
        />
      </div>
      <TextArea
        v-model="form.body"
        label="Текст отзыва"
        :maxlength="600"
        :rows="5"
        required
        :error="error('body')"
      />
      <fieldset class="rating">
        <legend class="rating__legend">Оценка</legend>
        <div class="rating__stars">
          <label v-for="n in 5" :key="n" class="rating__star" :class="{ 'is-on': n <= form.rating }">
            <input v-model="form.rating" type="radio" name="review-rating" :value="n" class="sr-only" />
            <AppIcon name="star" :size="30" />
            <span class="sr-only">{{ n }} из 5</span>
          </label>
          <span class="rating__value" aria-hidden="true">{{ form.rating }} из 5</span>
        </div>
        <p v-if="error('rating')" class="rating__error">{{ error('rating') }}</p>
      </fieldset>
      <CheckboxInput v-model="form.example" label="Это пример, а не настоящий отзыв">
        <template #hint>
          На сайте у отзыва будет плашка <span class="tag-example">пример</span> — родители увидят, что текст для образца.
          Пока на сайте есть примеры, пункт чек-листа «Реальные отзывы» не выполнен.
        </template>
      </CheckboxInput>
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
.list-note {
  margin-bottom: 12px;
}

.review__head {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px 10px;
  margin-bottom: 8px;
}

.stars {
  display: inline-flex;
  gap: 2px;
  color: #f2b705;
}

.stars .is-off {
  color: var(--line-2);
}

.review__body {
  color: var(--ink);
  overflow-wrap: anywhere;
}

.review__author {
  color: var(--ink);
  font-weight: 600;
}

.rating__legend {
  margin-bottom: 6px;
  font-size: 14px;
  font-weight: 600;
  color: var(--ink);
}

.rating__stars {
  display: flex;
  align-items: center;
  gap: 2px;
}

.rating__star {
  display: grid;
  place-items: center;
  width: 44px;
  height: 44px;
  border-radius: 10px;
  color: var(--line-2);
  cursor: pointer;
}

.rating__star.is-on {
  color: #f2b705;
}

.rating__star:hover {
  background: var(--soft);
}

.rating__star:has(input:focus-visible) {
  outline: 3px solid var(--teal);
  outline-offset: 2px;
}

.rating__value {
  margin-left: 10px;
  font-size: 14px;
  color: var(--muted);
}

.rating__error {
  margin-top: 6px;
  font-size: 13.5px;
  color: var(--danger-2);
}
</style>
