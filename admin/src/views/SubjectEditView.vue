<script setup lang="ts">
import { computed, onMounted, shallowRef } from 'vue'
import { useRouter } from 'vue-router'
import { api, errorMessage } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import ChipCheckboxes from '@/components/ui/ChipCheckboxes.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import SaveBar from '@/components/ui/SaveBar.vue'
import StringListEditor from '@/components/ui/StringListEditor.vue'
import SwitchToggle from '@/components/ui/SwitchToggle.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { loadTeachers, resetCatalog, teachersCache } from '@/composables/catalog'
import { confirmAction } from '@/composables/confirm'
import { useForm, useLoad, useUnsavedGuard } from '@/composables/forms'
import { toast } from '@/composables/toast'
import type { Subject, SubjectInput } from '@/types'

const props = defineProps<{ id: number | null }>()
const router = useRouter()

const BLANK: SubjectInput = {
  key: '',
  name: '',
  tab_label: '',
  accusative: '',
  school_note: '',
  topics: [],
  published: true,
  teacher_ids: [],
}

const subject = shallowRef<Subject | null>(null)
const { form, dirty, saving, reset, submit, error } = useForm<SubjectInput>(BLANK)

function inputOf(value: Subject): SubjectInput {
  return {
    key: value.key,
    name: value.name,
    tab_label: value.tab_label,
    accusative: value.accusative,
    school_note: value.school_note,
    topics: [...value.topics],
    published: value.published,
    teacher_ids: [...value.teacher_ids],
  }
}

const { loading, error: loadError, notFound, run: reload } = useLoad(
  async () => (props.id ? api.subjects.get(props.id) : null),
  (value) => {
    subject.value = value
    if (value) reset(inputOf(value))
  },
)

onMounted(() => {
  void reload()
  void loadTeachers().catch(() => undefined)
})

const isNew = computed(() => !props.id)
const title = computed(() => (isNew.value ? 'Новый предмет' : subject.value?.name || 'Предмет'))

const KEY_FORMAT = /^[a-z][a-z0-9_-]*$/
const keyProblem = computed(() => {
  const key = form.value.key.trim().toLowerCase()
  if (!key) return ''
  return KEY_FORMAT.test(key) ? '' : 'Только латинские буквы, цифры, «-» и «_», первая — буква. Например: math, physics.'
})
const keyChanged = computed(() => Boolean(subject.value) && form.value.key.trim().toLowerCase() !== subject.value?.key)

const accusativePreview = computed(() => {
  const value = form.value.accusative.trim() || form.value.name.trim().toLowerCase()
  return value ? `Записаться на ${value}` : ''
})

const teacherOptions = computed(() =>
  (teachersCache.value ?? []).map((t) => ({ value: t.id, label: t.name, note: t.published ? undefined : 'скрыт' })),
)

async function save() {
  if (keyProblem.value) {
    toast.error(`Код предмета: ${keyProblem.value}`)
    return
  }
  const payload: SubjectInput = { ...form.value, topics: form.value.topics.map((t) => t.trim()).filter(Boolean) }
  if (props.id) {
    const updated = await submit(() => api.subjects.update(props.id as number, payload), 'Сохранено')
    if (updated) {
      subject.value = updated
      reset(inputOf(updated))
      resetCatalog()
    }
    return
  }
  const created = await submit(() => api.subjects.create(payload), 'Предмет добавлен')
  if (created) {
    reset(inputOf(created))
    resetCatalog()
    await router.replace({ name: 'subject', params: { id: created.id } })
  }
}

function discard() {
  reset(subject.value ? inputOf(subject.value) : BLANK)
}

async function removeSubject() {
  const current = subject.value
  if (!current) return
  const ok = await confirmAction({
    title: `Удалить предмет «${current.name}»?`,
    message: 'Вкладка исчезнет с сайта и из формы записи. Заявки по этому предмету останутся — название в них сохранится.',
    details: ['Чтобы временно убрать предмет, достаточно выключить «Показывать на сайте».'],
    confirmText: 'Удалить',
    danger: true,
  })
  if (!ok) return
  try {
    await api.subjects.destroy(current.id)
    reset(inputOf(current))
    resetCatalog()
    toast.success('Предмет удалён')
    await router.push({ name: 'subjects' })
  } catch (e) {
    toast.error(errorMessage(e))
  }
}

useUnsavedGuard(() => dirty.value)
</script>

<template>
  <div class="page page--narrow">
    <PageHeader :title="title" :back="{ name: 'subjects' }" back-label="Предметы" />

    <PageState
      :loading="loading"
      :error="loadError"
      :not-found="notFound"
      back-to="/subjects"
      back-label="К списку предметов"
      @retry="reload"
    >
      <form class="stack stack--lg" @submit.prevent="save">
        <section class="card" aria-labelledby="h-main">
          <div class="card__head">
            <h2 id="h-main" class="card__title">Название и подписи</h2>
          </div>
          <div class="stack">
            <div class="grid-2">
              <TextInput
                v-model="form.name"
                label="Название"
                :maxlength="60"
                required
                placeholder="Физика"
                :error="error('name')"
              />
              <TextInput
                v-model="form.key"
                label="Код (латиницей)"
                :maxlength="30"
                required
                mono
                :spellcheck="false"
                autocomplete="off"
                placeholder="physics"
                hint="Технический код для формы записи на сайте. Менять его обычно незачем."
                :error="keyProblem || error('key')"
              />
            </div>
            <p v-if="keyChanged && !keyProblem" class="note note--sun">
              <AppIcon name="info" />
              <span>
                Вы меняете код. Это ничего не сломает — заявки и преподаватели останутся привязаны к предмету, —
                но обычно в этом нет нужды.
              </span>
            </p>
            <div class="grid-2">
              <TextInput
                v-model="form.tab_label"
                label="Подпись вкладки"
                :maxlength="60"
                :placeholder="form.name || 'как название'"
                hint="Если пусто — используется название."
                :error="error('tab_label')"
              />
              <TextInput
                v-model="form.accusative"
                label="Винительный падеж"
                :maxlength="60"
                :placeholder="form.name ? form.name.toLowerCase() : 'физику'"
                :hint="accusativePreview ? `Кнопка на сайте: «${accusativePreview}»` : 'Для кнопки «Записаться на …»: «на физику».'"
                :error="error('accusative')"
              />
            </div>
            <TextInput
              v-model="form.school_note"
              label="Строка под названием"
              :maxlength="120"
              counter
              placeholder="в школе — с 7 класса"
              hint="Короткое пояснение на вкладке предмета."
              :error="error('school_note')"
            />
            <SwitchToggle
              v-model="form.published"
              label="Показывать на сайте"
              hint="Скрытый предмет не виден на сайте и в форме записи; старые заявки по нему остаются."
            />
          </div>
        </section>

        <section class="card" aria-labelledby="h-topics">
          <h2 id="h-topics" class="sr-only">Темы</h2>
          <StringListEditor
            v-model="form.topics"
            legend="Темы (плашки на вкладке предмета)"
            :max="12"
            :maxlength="80"
            item-label="Тема"
            add-label="Добавить тему"
            placeholder="Законы Ньютона"
            hint="Короткие названия тем, с которыми помогаем: по одной в строке."
            :error="error('topics')"
          />
        </section>

        <section class="card" aria-labelledby="h-teachers">
          <h2 id="h-teachers" class="sr-only">Преподаватели</h2>
          <ChipCheckboxes
            v-model="form.teacher_ids"
            legend="Кто ведёт предмет"
            :options="teacherOptions"
            hint="То же самое можно отметить в карточке преподавателя."
            empty-text="Преподавателей пока нет — добавьте их в разделе «Преподаватели»."
            :error="error('teacher_ids') || error('teachers')"
          />
        </section>

        <section v-if="subject" class="card danger-zone" aria-labelledby="h-danger">
          <div>
            <h2 id="h-danger" class="card__title">Удалить предмет</h2>
            <p class="card__sub">Заявки по предмету сохранятся. Чтобы временно убрать — выключите «Показывать на сайте».</p>
          </div>
          <AppButton variant="danger" size="sm" icon="trash" @click="removeSubject">Удалить</AppButton>
        </section>

        <SaveBar
          :dirty="dirty"
          :saving="saving"
          :save-label="isNew ? 'Добавить предмет' : 'Сохранить'"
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
