<script setup lang="ts">
import { computed, onMounted, shallowRef } from 'vue'
import { useRouter } from 'vue-router'
import { api, errorMessage } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import ChipCheckboxes from '@/components/ui/ChipCheckboxes.vue'
import MarkedText from '@/components/ui/MarkedText.vue'
import ObjectListEditor from '@/components/ui/ObjectListEditor.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import PhotoUploader from '@/components/ui/PhotoUploader.vue'
import SaveBar from '@/components/ui/SaveBar.vue'
import StringListEditor from '@/components/ui/StringListEditor.vue'
import SwitchToggle from '@/components/ui/SwitchToggle.vue'
import TextInput from '@/components/ui/TextInput.vue'
import type { ListField } from '@/components/ui/types'
import { loadSubjects, resetCatalog, subjectsCache } from '@/composables/catalog'
import { confirmAction } from '@/composables/confirm'
import { useForm, useLoad, useUnsavedGuard } from '@/composables/forms'
import { toast } from '@/composables/toast'
import type { Teacher, TeacherInput, TitledText } from '@/types'

const props = defineProps<{ id: number | null }>()
const router = useRouter()

const BLANK: TeacherInput = {
  name: '',
  short_name: '',
  initials: '',
  highlights: ['', '', ''],
  details_label: 'Все дипломы и образование',
  details: [],
  published: true,
  subject_ids: [],
}

const teacher = shallowRef<Teacher | null>(null)
const { form, dirty, saving, reset, submit, error } = useForm<TeacherInput>(BLANK)

function inputOf(value: Teacher): TeacherInput {
  const highlights = [...value.highlights]
  while (highlights.length < 3) highlights.push('')
  return {
    name: value.name,
    short_name: value.short_name,
    initials: value.initials,
    highlights,
    details_label: value.details_label,
    details: value.details.map((d) => ({ title: d.title ?? '', text: d.text ?? '' })),
    published: value.published,
    subject_ids: [...value.subject_ids],
  }
}

const { loading, error: loadError, notFound, run: reload } = useLoad(
  async () => (props.id ? api.teachers.get(props.id) : null),
  (value) => {
    teacher.value = value
    if (value) reset(inputOf(value))
  },
)

onMounted(() => {
  void reload()
  void loadSubjects().catch(() => undefined)
})

const isNew = computed(() => !props.id)
const title = computed(() => (isNew.value ? 'Новый преподаватель' : teacher.value?.name || 'Преподаватель'))

// Как сервер заполнит пустые поля: «Артём Филимонов» → «Артём Ф.», «АФ».
const nameParts = computed(() => form.value.name.trim().split(/\s+/).filter(Boolean))
const derivedShort = computed(() => {
  const [first, second] = nameParts.value
  if (!first) return ''
  return second ? `${first} ${second[0]}.` : first
})
const derivedInitials = computed(() =>
  nameParts.value
    .slice(0, 2)
    .map((part) => part[0] ?? '')
    .join('')
    .toUpperCase(),
)

const subjectOptions = computed(() =>
  (subjectsCache.value ?? []).map((s) => ({ value: s.id, label: s.name, note: s.published ? undefined : 'скрыт' })),
)
const previewSubjects = computed(() => {
  const names = new Map((subjectsCache.value ?? []).map((s) => [s.id, s.name]))
  return form.value.subject_ids.map((id) => names.get(id)).filter((name): name is string => Boolean(name))
})

const detailFields: ListField<keyof TitledText & string>[] = [
  { key: 'title', label: 'Заголовок', maxlength: 80, placeholder: 'Олимпиады', wide: true },
  {
    key: 'text',
    label: 'Текст',
    type: 'textarea',
    maxlength: 2000,
    required: true,
    placeholder: 'Победитель регионального этапа ВсОШ по математике (2021)…',
    rows: 3,
  },
]

async function save() {
  const payload: TeacherInput = {
    ...form.value,
    highlights: form.value.highlights.map((h) => h.trim()).filter(Boolean),
  }
  if (props.id) {
    const updated = await submit(() => api.teachers.update(props.id as number, payload), 'Сохранено')
    if (updated) {
      teacher.value = updated
      reset(inputOf(updated))
      resetCatalog()
    }
    return
  }
  const created = await submit(() => api.teachers.create(payload), 'Преподаватель добавлен — теперь можно загрузить фото')
  if (created) {
    reset(inputOf(created))
    resetCatalog()
    await router.replace({ name: 'teacher', params: { id: created.id } })
  }
}

function discard() {
  reset(teacher.value ? inputOf(teacher.value) : BLANK)
}

function onPhoto(updated: Teacher) {
  teacher.value = updated
  resetCatalog()
}

async function removeTeacher() {
  const current = teacher.value
  if (!current) return
  const ok = await confirmAction({
    title: `Удалить преподавателя «${current.name}»?`,
    message: 'Карточка и фото исчезнут с сайта. Заявки, где он был назначен, останутся — без преподавателя.',
    details: ['Если человек временно не ведёт занятия, лучше просто скрыть его переключателем «Показывать на сайте».'],
    confirmText: 'Удалить',
    danger: true,
  })
  if (!ok) return
  try {
    await api.teachers.destroy(current.id)
    reset(inputOf(current)) // чтобы не спрашивать про несохранённые изменения
    resetCatalog()
    toast.success('Преподаватель удалён')
    await router.push({ name: 'teachers' })
  } catch (e) {
    toast.error(errorMessage(e))
  }
}

useUnsavedGuard(() => dirty.value)
</script>

<template>
  <div class="page page--narrow">
    <PageHeader :title="title" :back="{ name: 'teachers' }" back-label="Преподаватели" />

    <PageState
      :loading="loading"
      :error="loadError"
      :not-found="notFound"
      back-to="/teachers"
      back-label="К списку преподавателей"
      @retry="reload"
    >
      <form class="stack stack--lg" @submit.prevent="save">
        <section class="card" aria-labelledby="h-main">
          <div class="card__head">
            <h2 id="h-main" class="card__title">Основное</h2>
          </div>
          <div class="stack">
            <TextInput
              v-model="form.name"
              label="Имя и фамилия"
              :maxlength="80"
              required
              autocomplete="off"
              placeholder="Артём Филимонов"
              :error="error('name')"
            />
            <div class="grid-2">
              <TextInput
                v-model="form.short_name"
                label="Короткое имя"
                :maxlength="40"
                placeholder="заполнится само"
                :hint="derivedShort && !form.short_name ? `Если оставить пустым: «${derivedShort}». Видно в подборе преподавателя.` : 'Видно в подборе преподавателя на первом экране.'"
                :error="error('short_name')"
              />
              <TextInput
                v-model="form.initials"
                label="Инициалы"
                :maxlength="3"
                placeholder="заполнится само"
                :hint="derivedInitials && !form.initials ? `Если оставить пустым: «${derivedInitials}». Показываются, пока нет фото.` : 'Показываются, пока нет фото.'"
                :error="error('initials')"
              />
            </div>
            <SwitchToggle
              v-model="form.published"
              label="Показывать на сайте"
              hint="Скрытый преподаватель остаётся в админке и в заявках, но не виден родителям."
            />
          </div>
        </section>

        <section class="card" aria-labelledby="h-photo">
          <div class="card__head">
            <div>
              <h2 id="h-photo" class="card__title">Фото</h2>
              <p class="card__sub">Загружается сразу, отдельно от кнопки «Сохранить».</p>
            </div>
          </div>
          <PhotoUploader
            v-if="teacher"
            :teacher="teacher"
            :name="form.name"
            :initials="form.initials || derivedInitials"
            :subjects="previewSubjects"
            :highlights="form.highlights"
            @updated="onPhoto"
          />
          <p v-else class="note note--plain">
            <AppIcon name="info" />
            <span>Сначала сохраните преподавателя — после этого здесь можно будет загрузить фото.</span>
          </p>
        </section>

        <section class="card" aria-labelledby="h-subjects">
          <h2 id="h-subjects" class="sr-only">Предметы</h2>
          <ChipCheckboxes
            v-model="form.subject_ids"
            legend="Предметы"
            :options="subjectOptions"
            hint="Преподаватель появится на вкладках этих предметов и в подборе на первом экране."
            empty-text="Предметов пока нет — добавьте их в разделе «Предметы»."
            :error="error('subject_ids') || error('subjects')"
          />
        </section>

        <section class="card" aria-labelledby="h-highlights">
          <h2 id="h-highlights" class="sr-only">Главные факты</h2>
          <StringListEditor
            v-model="form.highlights"
            legend="Главные факты (под именем в карточке)"
            :max="5"
            :maxlength="220"
            multiline
            item-label="Факт"
            add-label="Добавить факт"
            placeholder="**Победитель** регионального этапа ВсОШ по математике"
            :error="error('highlights')"
          >
            <template #hint>
              Лучше всего смотрятся три факта. Двойные звёздочки выделяют слова жирным:
              <code>**Победитель**</code> → <MarkedText text="**Победитель** регионального этапа" />.
            </template>
          </StringListEditor>
        </section>

        <section class="card" aria-labelledby="h-details">
          <h2 id="h-details" class="sr-only">Дипломы и образование</h2>
          <div class="stack">
            <TextInput
              v-model="form.details_label"
              label="Подпись раскрывающейся кнопки"
              :maxlength="60"
              hint="Например: «Все дипломы и образование» или «Образование и опыт»."
              :error="error('details_label')"
            />
            <ObjectListEditor
              v-model="form.details"
              legend="Дипломы и образование (раскрываются по кнопке)"
              :fields="detailFields"
              :max="10"
              item-label="Раздел"
              add-label="Добавить раздел"
              title-key="title"
              :blank="() => ({ title: '', text: '' })"
              :error="error('details')"
            />
          </div>
        </section>

        <section v-if="teacher" class="card danger-zone" aria-labelledby="h-danger">
          <div>
            <h2 id="h-danger" class="card__title">Удалить преподавателя</h2>
            <p class="card__sub">Чтобы временно убрать с сайта, достаточно выключить «Показывать на сайте».</p>
          </div>
          <AppButton variant="danger" size="sm" icon="trash" @click="removeTeacher">Удалить</AppButton>
        </section>

        <SaveBar
          :dirty="dirty"
          :saving="saving"
          :save-label="isNew ? 'Добавить преподавателя' : 'Сохранить'"
          :always-enabled="isNew"
          :hide-discard="isNew"
          @discard="discard"
        />
      </form>
    </PageState>
  </div>
</template>

<style scoped>
.danger-zone {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px 20px;
}
</style>
