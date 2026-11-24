<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { api, errorMessage } from '@/api'
import { confirmAction } from '@/composables/confirm'
import { toast } from '@/composables/toast'
import { initials as makeInitials } from '@/format'
import type { Teacher } from '@/types'
import AppButton from './AppButton.vue'
import AppIcon from './AppIcon.vue'
import AppSpinner from './AppSpinner.vue'
import MarkedText from './MarkedText.vue'

// Фото преподавателя: перетаскивание или выбор файла, проверка типа и размера до отправки,
// превью варианта card (4:3) — так карточка выглядит на сайте.
const PHOTO_TYPES = ['image/jpeg', 'image/png', 'image/webp']
const PHOTO_MAX_SIZE = 10 * 1024 * 1024

const props = defineProps<{
  teacher: Teacher
  /** Данные из формы (могут быть ещё не сохранены) — для превью карточки. */
  name: string
  initials: string
  subjects: string[]
  highlights: string[]
}>()

const emit = defineEmits<{ updated: [teacher: Teacher] }>()

const input = ref<HTMLInputElement>()
const zone = ref<HTMLElement>()
const dragging = ref(false)
const uploading = ref(false)
const removing = ref(false)
const error = ref('')
const localUrl = ref<string | null>(null)

const photoSrc = computed(() => localUrl.value ?? props.teacher.photo?.card ?? null)
const shownInitials = computed(() => props.initials || makeInitials(props.name) || '?')
const previewHighlights = computed(() => props.highlights.map((h) => h.trim()).filter(Boolean).slice(0, 3))

function validate(file: File): string {
  if (!PHOTO_TYPES.includes(file.type)) {
    return 'Нужен файл JPEG, PNG или WebP. Фото с iPhone в формате HEIC сначала сохраните как JPEG.'
  }
  if (file.size === 0) return 'Файл пустой.'
  if (file.size > PHOTO_MAX_SIZE) {
    const mb = (file.size / 1024 / 1024).toFixed(1).replace('.', ',')
    return `Файл весит ${mb} МБ — можно не больше 10 МБ. Уменьшите фото и попробуйте снова.`
  }
  return ''
}

function revokeLocal() {
  if (localUrl.value) URL.revokeObjectURL(localUrl.value)
  localUrl.value = null
}

async function upload(file: File) {
  error.value = validate(file)
  if (error.value) return
  revokeLocal()
  localUrl.value = URL.createObjectURL(file)
  uploading.value = true
  try {
    const teacher = await api.teachers.uploadPhoto(props.teacher.id, file)
    emit('updated', teacher)
    toast.success('Фото загружено')
  } catch (e) {
    error.value = errorMessage(e)
    toast.error(error.value)
  } finally {
    uploading.value = false
    revokeLocal()
  }
}

function onPick(event: Event) {
  const target = event.target as HTMLInputElement
  const file = target.files?.[0]
  target.value = ''
  if (file) void upload(file)
}

function onDragOver(event: DragEvent) {
  if (!event.dataTransfer?.types.includes('Files')) return
  event.preventDefault()
  event.dataTransfer.dropEffect = 'copy'
  dragging.value = true
}

function onDragLeave(event: DragEvent) {
  if (!zone.value?.contains(event.relatedTarget as Node | null)) dragging.value = false
}

function onDrop(event: DragEvent) {
  event.preventDefault()
  dragging.value = false
  if (uploading.value) return
  const file = event.dataTransfer?.files?.[0]
  if (file) void upload(file)
}

async function removePhoto() {
  const ok = await confirmAction({
    title: 'Удалить фото?',
    message: 'На сайте вместо фото снова появятся инициалы. Загрузить новое можно в любой момент.',
    confirmText: 'Удалить фото',
    danger: true,
  })
  if (!ok) return
  removing.value = true
  try {
    emit('updated', await api.teachers.deletePhoto(props.teacher.id))
    toast.success('Фото удалено')
  } catch (e) {
    toast.error(errorMessage(e))
  } finally {
    removing.value = false
  }
}

// Файл, брошенный мимо зоны, браузер открыл бы вместо админки — с потерей несохранённой формы.
function guardWindow(event: DragEvent) {
  if (event.dataTransfer?.types.includes('Files') && !zone.value?.contains(event.target as Node)) {
    event.preventDefault()
  }
}

onMounted(() => {
  window.addEventListener('dragover', guardWindow)
  window.addEventListener('drop', guardWindow)
})

onBeforeUnmount(() => {
  window.removeEventListener('dragover', guardWindow)
  window.removeEventListener('drop', guardWindow)
  revokeLocal()
})
</script>

<template>
  <div class="photo">
    <div class="photo__preview">
      <p class="photo__caption">Так карточка выглядит на сайте</p>
      <article class="tcard" aria-label="Превью карточки преподавателя">
        <div class="tcard__ph">
          <img v-if="photoSrc" :src="photoSrc" :alt="`Фото: ${name || 'преподаватель'}`" :class="{ 'is-busy': uploading }" />
          <template v-else>
            <b aria-hidden="true">{{ shownInitials }}</b>
            <small><AppIcon name="cam" :size="14" />место для фото</small>
          </template>
          <span v-if="uploading" class="tcard__busy"><AppSpinner :size="30" label="Загружаем фото" /></span>
        </div>
        <div class="tcard__body">
          <h3>{{ name || 'Имя преподавателя' }}</h3>
          <div v-if="subjects.length" class="tcard__subj">
            <span v-for="subject in subjects" :key="subject">{{ subject }}</span>
          </div>
          <ul v-if="previewHighlights.length" class="tcard__hl">
            <li v-for="(line, index) in previewHighlights" :key="index">
              <AppIcon name="check" :size="18" />
              <MarkedText :text="line" />
            </li>
          </ul>
        </div>
      </article>
    </div>

    <div class="photo__side">
      <div
        ref="zone"
        class="drop"
        :class="{ 'is-over': dragging, 'is-busy': uploading }"
        @dragenter="onDragOver"
        @dragover="onDragOver"
        @dragleave="onDragLeave"
        @drop="onDrop"
      >
        <AppIcon name="image" :size="28" class="drop__icon" />
        <p class="drop__title">{{ dragging ? 'Отпустите файл' : 'Перетащите фото сюда' }}</p>
        <p class="drop__or">или</p>
        <AppButton variant="teal" icon="upload" :loading="uploading" @click="input?.click()">
          {{ teacher.photo ? 'Выбрать другое фото' : 'Выбрать файл' }}
        </AppButton>
        <input
          ref="input"
          class="sr-only"
          type="file"
          accept="image/jpeg,image/png,image/webp"
          tabindex="-1"
          aria-hidden="true"
          @change="onPick"
        />
      </div>
      <p v-if="error" class="photo__error" role="alert"><AppIcon name="alert" :size="18" />{{ error }}</p>
      <ul class="photo__rules">
        <li>JPEG, PNG или WebP, до 10 МБ.</li>
        <li>На сайте фото обрезается до 4:3 с упором на лицо — лучше портрет с запасом по краям.</li>
        <li>Геолокация и другие метаданные удаляются при загрузке.</li>
      </ul>
      <AppButton
        v-if="teacher.photo"
        variant="danger"
        size="sm"
        icon="trash"
        :loading="removing"
        :disabled="uploading"
        @click="removePhoto"
      >
        Удалить фото
      </AppButton>
    </div>
  </div>
</template>

<style scoped>
.photo {
  display: grid;
  grid-template-columns: minmax(0, 340px) minmax(0, 1fr);
  gap: 24px;
  align-items: start;
}

.photo__caption {
  margin-bottom: 8px;
  font-size: 13px;
  font-weight: 600;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  color: var(--muted);
}

/* Карточка — как .tcard на сайте */
.tcard {
  display: flex;
  flex-direction: column;
  background: #fff;
  border: 1px solid var(--line);
  border-radius: var(--r-l);
  overflow: hidden;
  box-shadow: var(--sh-s);
}

.tcard__ph {
  position: relative;
  aspect-ratio: 4 / 3;
  display: grid;
  place-items: center;
  background: linear-gradient(160deg, var(--teal-50), #cfe6e2);
}

.tcard__ph img {
  width: 100%;
  height: 100%;
  object-fit: cover;
}

.tcard__ph img.is-busy {
  opacity: 0.55;
}

.tcard__ph b {
  font: 800 64px/1 var(--f-display);
  color: rgba(8, 82, 79, 0.28);
  letter-spacing: -0.02em;
}

.tcard__ph small {
  position: absolute;
  left: 14px;
  bottom: 12px;
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 12px;
  color: var(--teal-2);
  background: rgba(255, 255, 255, 0.75);
  padding: 4px 9px;
  border-radius: 999px;
}

.tcard__busy {
  position: absolute;
  inset: 0;
  display: grid;
  place-items: center;
  color: var(--teal-2);
}

.tcard__body {
  padding: 18px 20px 20px;
}

.tcard h3 {
  font-size: 20px;
  font-weight: 700;
}

.tcard__subj {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  margin-top: 10px;
}

.tcard__subj span {
  font-size: 13px;
  font-weight: 600;
  color: var(--teal-2);
  background: var(--teal-50);
  padding: 3px 9px;
  border-radius: 999px;
}

.tcard__hl {
  display: grid;
  gap: 10px;
  margin-top: 14px;
}

.tcard__hl li {
  display: grid;
  grid-template-columns: 20px 1fr;
  gap: 8px;
  font-size: 14.5px;
  line-height: 1.45;
}

.tcard__hl .icon {
  color: var(--ok);
  margin-top: 1px;
}

.photo__side {
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 14px;
}

.drop {
  display: flex;
  flex-direction: column;
  align-items: center;
  gap: 6px;
  width: 100%;
  padding: 28px 20px;
  border: 2px dashed var(--line-2);
  border-radius: var(--r);
  background: var(--soft-2);
  text-align: center;
  transition:
    border-color 0.15s,
    background-color 0.15s;
}

.drop.is-over {
  border-color: var(--teal);
  background: var(--teal-50);
}

.drop.is-busy {
  opacity: 0.7;
}

.drop__icon {
  color: var(--teal);
}

.drop__title {
  font-weight: 600;
  color: var(--ink);
}

.drop__or {
  font-size: 13px;
  color: var(--muted);
  margin-bottom: 4px;
}

.photo__error {
  display: flex;
  gap: 8px;
  font-size: 14px;
  font-weight: 500;
  color: var(--danger-2);
}

.photo__rules {
  display: grid;
  gap: 4px;
  padding-left: 18px;
  list-style: disc;
  font-size: 13.5px;
  color: var(--muted);
}

@media (max-width: 760px) {
  .photo {
    grid-template-columns: minmax(0, 1fr);
  }

  .photo__preview {
    max-width: 360px;
  }
}

@media (pointer: coarse) {
  .drop__title,
  .drop__or {
    display: none;
  }
}
</style>
