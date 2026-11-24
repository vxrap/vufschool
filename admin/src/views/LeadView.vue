<script setup lang="ts">
import { computed, nextTick, onMounted, reactive, ref, shallowRef, watch } from 'vue'
import { useRouter } from 'vue-router'
import { api, errorMessage } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import CheckboxInput from '@/components/ui/CheckboxInput.vue'
import CopyButton from '@/components/ui/CopyButton.vue'
import type { IconName } from '@/components/ui/icons'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import RadioGroup from '@/components/ui/RadioGroup.vue'
import SelectInput from '@/components/ui/SelectInput.vue'
import StatusBadge from '@/components/ui/StatusBadge.vue'
import TextArea from '@/components/ui/TextArea.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { isAdmin } from '@/composables/auth'
import { loadSubjects, loadTeachers, subjectsCache, teachersCache } from '@/composables/catalog'
import { confirmAction } from '@/composables/confirm'
import { useForm, useLoad, useUnsavedGuard } from '@/composables/forms'
import { refreshNewLeads } from '@/composables/newLeads'
import { toast } from '@/composables/toast'
import { formatDateTime, formatWhen, fromLocalInput, toLocalInput } from '@/format'
import {
  CONTACT_LABELS,
  CONTACT_METHODS,
  FORMAT_LABELS,
  FORMATS,
  GOAL_LABELS,
  GOALS,
  GRADES,
  LEAD_FIELD_LABELS,
  STATUS_LABELS,
  STATUSES,
  UTM_LABELS,
  formatLabel,
  goalLabel,
  statusLabel,
} from '@/labels'
import { lastLeadsQuery } from '@/navigation'
import type { ContactMethod, Goal, Lead, LeadChanges, LeadEvent, LeadStatus, LessonFormat } from '@/types'

const props = defineProps<{ id: number }>()
const router = useRouter()

const lead = shallowRef<Lead | null>(null)
const backTo = computed(() => ({ name: 'leads', query: lastLeadsQuery() }))

const { loading, error: loadError, notFound, run: reload } = useLoad(
  () => api.leads.get(props.id),
  (value) => {
    lead.value = value
    syncControls(value)
    editing.value = false
  },
)

watch(() => props.id, reload, { immediate: true })
onMounted(() => {
  void loadSubjects().catch(() => undefined)
  void loadTeachers().catch(() => undefined)
})

/* ---------- Статус, преподаватель, пробное ---------- */

const statusValue = ref<LeadStatus>('new')
const teacherValue = ref<number | null>(null)
const trialValue = ref('')
const moveToTrial = ref(true)
const busy = reactive({ status: false, teacher: false, trial: false, note: false, remove: false })

function syncControls(value: Lead) {
  statusValue.value = value.status
  teacherValue.value = value.teacher_id
  trialValue.value = toLocalInput(value.trial_at)
}

async function patch(changes: LeadChanges, key: 'status' | 'teacher' | 'trial', success: string): Promise<boolean> {
  if (!lead.value) return false
  busy[key] = true
  try {
    const updated = await api.leads.update(lead.value.id, changes)
    lead.value = updated
    syncControls(updated)
    toast.success(success)
    if ('status' in changes) void refreshNewLeads()
    return true
  } catch (error) {
    toast.error(errorMessage(error))
    syncControls(lead.value)
    return false
  } finally {
    busy[key] = false
  }
}

const statusOptions = STATUSES.map((value) => ({ value, label: STATUS_LABELS[value] }))

function saveStatus(value: LeadStatus) {
  if (lead.value && value !== lead.value.status) void patch({ status: value }, 'status', `Статус: ${STATUS_LABELS[value]}`)
}

const teacherOptions = computed(() => {
  const list = (teachersCache.value ?? []).map((t) => ({
    value: t.id as number | null,
    label: t.published ? t.name : `${t.name} (скрыт на сайте)`,
  }))
  const current = lead.value
  if (current?.teacher_id && !list.some((o) => o.value === current.teacher_id)) {
    list.unshift({ value: current.teacher_id, label: current.teacher_name ?? `Преподаватель №${current.teacher_id}` })
  }
  return [{ value: null as number | null, label: '— не назначен —' }, ...list]
})

function saveTeacher(value: number | null) {
  if (!lead.value || value === lead.value.teacher_id) return
  const name = teacherOptions.value.find((o) => o.value === value)?.label ?? ''
  void patch({ teacher_id: value }, 'teacher', value ? `Назначен преподаватель: ${name}` : 'Преподаватель снят')
}

const trialChanged = computed(() => trialValue.value !== toLocalInput(lead.value?.trial_at))
const offerTrialStatus = computed(
  () => Boolean(trialValue.value) && (lead.value?.status === 'new' || lead.value?.status === 'in_progress'),
)

async function saveTrial() {
  const iso = trialValue.value ? fromLocalInput(trialValue.value) : null
  if (trialValue.value && !iso) {
    toast.error('Укажите дату и время пробного занятия.')
    return
  }
  const changes: LeadChanges = { trial_at: iso }
  if (iso && offerTrialStatus.value && moveToTrial.value) changes.status = 'trial'
  await patch(changes, 'trial', iso ? `Пробное занятие: ${formatDateTime(iso)}` : 'Пробное занятие убрано')
}

async function clearTrial() {
  trialValue.value = ''
  await patch({ trial_at: null }, 'trial', 'Пробное занятие убрано')
}

/* ---------- Изменение данных ---------- */

interface EditForm {
  name: string
  phone: string
  grade: number | null
  subject_id: number | null
  goal: Goal | null
  lesson_format: LessonFormat | null
  contact_method: ContactMethod
}

const editing = ref(false)
const nameInput = ref<{ focus: () => void }>()
const edit = useForm<EditForm>({
  name: '',
  phone: '',
  grade: null,
  subject_id: null,
  goal: null,
  lesson_format: null,
  contact_method: 'call',
})

function editableOf(value: Lead): EditForm {
  return {
    name: value.name,
    phone: value.phone_display,
    grade: value.grade,
    subject_id: value.subject_id,
    goal: value.goal,
    lesson_format: value.lesson_format,
    contact_method: value.contact_method,
  }
}

function startEdit() {
  if (!lead.value) return
  edit.reset(editableOf(lead.value))
  editing.value = true
  void nextTick(() => nameInput.value?.focus())
}

function cancelEdit() {
  editing.value = false
}

async function saveEdit() {
  const current = lead.value
  if (!current) return
  const original = editableOf(current)
  const form = edit.form.value
  const changes: Record<string, unknown> = {}
  for (const key of Object.keys(original) as (keyof EditForm)[]) {
    const next = typeof form[key] === 'string' ? (form[key] as string).trim() : form[key]
    if (next !== original[key]) changes[key] = next
  }
  if (!Object.keys(changes).length) {
    editing.value = false
    return
  }
  const updated = await edit.submit(() => api.leads.update(current.id, changes as LeadChanges), 'Данные заявки сохранены')
  if (updated) {
    lead.value = updated
    syncControls(updated)
    editing.value = false
  }
}

const gradeOptions = [{ value: null as number | null, label: '— не указан —' }, ...GRADES.map((g) => ({ value: g as number | null, label: `${g} класс` }))]
const goalOptions = [{ value: null as Goal | null, label: '— не указана —' }, ...GOALS.map((g) => ({ value: g as Goal | null, label: GOAL_LABELS[g] }))]
const formatOptions = [
  { value: null as LessonFormat | null, label: '— не указан —' },
  ...FORMATS.map((f) => ({ value: f as LessonFormat | null, label: FORMAT_LABELS[f] })),
]
const contactOptions = CONTACT_METHODS.map((value) => ({ value, label: CONTACT_LABELS[value] }))
const subjectOptions = computed(() => {
  const list = (subjectsCache.value ?? []).map((s) => ({ value: s.id as number | null, label: s.name }))
  return [{ value: null as number | null, label: '— не указан —' }, ...list]
})

/* ---------- Лента и заметки ---------- */

const noteText = ref('')
const NOTE_MAX = 2000

async function addNote() {
  const body = noteText.value.trim()
  if (!body || !lead.value) return
  busy.note = true
  try {
    lead.value = await api.leads.addNote(lead.value.id, body)
    noteText.value = ''
    toast.success('Заметка добавлена')
  } catch (error) {
    toast.error(errorMessage(error))
  } finally {
    busy.note = false
  }
}

// Новые события сверху — рядом с формой заметки.
const events = computed(() =>
  [...(lead.value?.events ?? [])].reverse().map((event) => ({ event, view: describe(event) })),
)

interface EventView {
  icon: IconName
  title: string
  from?: string
  to?: string
  statusFrom?: string
  statusTo?: string
  body?: string
}

function describe(event: LeadEvent): EventView {
  const data = event.data ?? {}
  switch (event.kind) {
    case 'created':
      return { icon: 'inbox', title: 'Заявка пришла с сайта' }
    case 'status':
      return { icon: 'refresh', title: 'Статус изменён', statusFrom: data.from ?? undefined, statusTo: data.to ?? undefined }
    case 'teacher':
      if (!data.from) return { icon: 'teacher', title: `Назначен преподаватель: ${data.to ?? '—'}` }
      if (!data.to) return { icon: 'teacher', title: `Преподаватель снят (был ${data.from})` }
      return { icon: 'teacher', title: 'Преподаватель изменён', from: data.from, to: data.to }
    case 'trial':
      if (!data.from) return { icon: 'cal', title: `Пробное занятие назначено: ${formatDateTime(data.to)}` }
      if (!data.to) return { icon: 'cal', title: `Пробное занятие отменено (было ${formatDateTime(data.from)})` }
      return { icon: 'cal', title: 'Пробное занятие перенесено', from: formatDateTime(data.from), to: formatDateTime(data.to) }
    case 'edit': {
      const fields = (data.fields ?? []).map((f) => LEAD_FIELD_LABELS[f] ?? f)
      return { icon: 'pen', title: fields.length ? `Изменены данные: ${fields.join(', ')}` : 'Изменены данные' }
    }
    case 'note':
      return { icon: 'chat', title: 'Заметка', body: event.body }
    default:
      return { icon: 'info', title: String(event.kind) }
  }
}

function author(event: LeadEvent): string {
  if (event.user_name) return event.user_name
  return event.kind === 'created' ? 'Сайт' : 'Система'
}

/* ---------- Детали ---------- */

const details = computed(() => {
  const value = lead.value
  if (!value) return []
  const rows: { label: string; value: string; muted?: boolean }[] = [
    { label: 'Класс', value: value.grade ? `${value.grade} класс` : '—' },
    {
      label: 'Предмет',
      value: value.subject_name ? value.subject_name + (value.subject_id ? '' : ' (предмет удалён из списка)') : '—',
    },
    { label: 'Цель', value: goalLabel(value.goal) || '—' },
    { label: 'Формат', value: formatLabel(value.lesson_format) || '—' },
  ]
  for (const [key, text] of Object.entries(value.utm ?? {})) {
    rows.push({ label: `UTM · ${UTM_LABELS[key] ?? key}`, value: text })
  }
  rows.push({ label: 'Откуда пришли', value: value.referrer || 'прямой заход или источник скрыт' , muted: !value.referrer })
  rows.push({ label: 'Согласие на обработку ПДн', value: value.consent_at ? formatDateTime(value.consent_at) : 'нет отметки' })
  rows.push({ label: 'Заявка создана', value: formatDateTime(value.created_at) })
  return rows
})

/* ---------- Удаление (только администратор) ---------- */

async function removeLead() {
  const current = lead.value
  if (!current) return
  const ok = await confirmAction({
    title: `Удалить заявку №${current.id}?`,
    message:
      'Удаление — только по запросу родителя на удаление персональных данных (152-ФЗ). ' +
      'Заявка, контакты и вся история будут стёрты без возможности восстановления.',
    details: ['Если родитель просто отказался — поставьте статус «Отказ», для мусорных заявок — «Спам».'],
    confirmText: 'Удалить навсегда',
    danger: true,
  })
  if (!ok) return
  busy.remove = true
  try {
    await api.leads.destroy(current.id)
    noteText.value = ''
    editing.value = false
    trialValue.value = toLocalInput(current.trial_at)
    toast.success(`Заявка №${current.id} удалена`)
    void refreshNewLeads()
    await router.push(backTo.value)
  } catch (error) {
    toast.error(errorMessage(error))
  } finally {
    busy.remove = false
  }
}

useUnsavedGuard(() => (editing.value && edit.dirty.value) || noteText.value.trim() !== '' || (Boolean(lead.value) && trialChanged.value))

const tel = computed(() => (lead.value ? `tel:+${lead.value.phone}` : ''))
</script>

<template>
  <div class="page">
    <PageHeader :title="lead?.name ?? 'Заявка'" :back="backTo" back-label="Заявки">
      <template #badge><StatusBadge v-if="lead" :status="lead.status" /></template>
      <template v-if="lead" #sub>Заявка №{{ lead.id }} · {{ formatWhen(lead.created_at) }}</template>
    </PageHeader>

    <PageState
      :loading="loading && !lead"
      :error="loadError"
      :not-found="notFound"
      back-to="/leads"
      back-label="К списку заявок"
      @retry="reload"
    >
      <div v-if="lead" class="lead">
        <!-- Контакты / изменение данных -->
        <section class="card lead__contact" aria-labelledby="h-contact">
          <div class="card__head">
            <h2 id="h-contact" class="card__title">{{ editing ? 'Изменить данные' : 'Контакты' }}</h2>
            <AppButton v-if="!editing" size="sm" icon="pen" @click="startEdit">Изменить данные</AppButton>
          </div>

          <form v-if="editing" class="stack" @submit.prevent="saveEdit">
            <div class="grid-2">
              <TextInput
                ref="nameInput"
                v-model="edit.form.value.name"
                label="Имя"
                :maxlength="80"
                required
                autocomplete="off"
                :error="edit.error('name')"
              />
              <TextInput
                v-model="edit.form.value.phone"
                label="Телефон"
                type="tel"
                inputmode="tel"
                required
                autocomplete="off"
                hint="Российский номер из 11 цифр"
                :error="edit.error('phone')"
              />
            </div>
            <RadioGroup
              v-model="edit.form.value.contact_method"
              legend="Как связаться"
              :options="contactOptions"
              :error="edit.error('contact_method')"
            />
            <div class="grid-2">
              <SelectInput v-model="edit.form.value.grade" label="Класс" :options="gradeOptions" :error="edit.error('grade')" />
              <SelectInput
                v-model="edit.form.value.subject_id"
                label="Предмет"
                :options="subjectOptions"
                :error="edit.error('subject_id') || edit.error('subject')"
              />
              <SelectInput v-model="edit.form.value.goal" label="Цель" :options="goalOptions" :error="edit.error('goal')" />
              <SelectInput
                v-model="edit.form.value.lesson_format"
                label="Формат"
                :options="formatOptions"
                :error="edit.error('lesson_format')"
              />
            </div>
            <div class="row row--end">
              <AppButton variant="quiet" :disabled="edit.saving.value" @click="cancelEdit">Отмена</AppButton>
              <AppButton type="submit" variant="sun" icon="check" :loading="edit.saving.value">Сохранить</AppButton>
            </div>
          </form>

          <div v-else class="contact">
            <div class="contact__phone">
              <a :href="tel" class="btn btn--teal contact__call">
                <AppIcon name="phone" />
                <span class="tabular">{{ lead.phone_display }}</span>
              </a>
              <CopyButton :text="lead.phone_display" label="Скопировать номер" />
            </div>
            <p class="contact__method">
              <AppIcon :name="lead.contact_method === 'call' ? 'phone' : 'chat'" :size="18" />
              <span>Как связаться: <b>{{ CONTACT_LABELS[lead.contact_method] }}</b></span>
            </p>
          </div>
        </section>

        <!-- Работа с заявкой -->
        <section class="card lead__controls" aria-labelledby="h-work">
          <h2 id="h-work" class="card__title lead__controls-title">Работа с заявкой</h2>
          <div class="stack">
            <div class="control-row">
              <SelectInput
                v-model="statusValue"
                label="Статус"
                :options="statusOptions"
                :disabled="busy.status"
                @update:model-value="saveStatus"
              />
              <span v-if="busy.status" class="control-row__busy" role="status">Сохраняем…</span>
            </div>
            <div class="control-row">
              <SelectInput
                v-model="teacherValue"
                label="Преподаватель"
                :options="teacherOptions"
                :disabled="busy.teacher"
                @update:model-value="saveTeacher"
              />
              <span v-if="busy.teacher" class="control-row__busy" role="status">Сохраняем…</span>
            </div>

            <form class="trial" @submit.prevent="saveTrial">
              <TextInput v-model="trialValue" label="Пробное занятие" type="datetime-local" hint="Дата и время по вашим часам" />
              <CheckboxInput
                v-if="offerTrialStatus && trialChanged"
                v-model="moveToTrial"
                label="Перевести в статус «Пробное занятие»"
              />
              <div class="row">
                <AppButton type="submit" variant="teal" size="sm" icon="cal" :loading="busy.trial" :disabled="!trialChanged">
                  {{ lead.trial_at ? 'Сохранить время' : 'Назначить' }}
                </AppButton>
                <AppButton v-if="lead.trial_at" size="sm" variant="quiet" :disabled="busy.trial" @click="clearTrial">
                  Убрать пробное
                </AppButton>
              </div>
            </form>
          </div>
        </section>

        <!-- Детали -->
        <section class="card lead__details" aria-labelledby="h-details">
          <h2 id="h-details" class="card__title lead__section-title">Детали заявки</h2>
          <dl class="facts">
            <div v-for="row in details" :key="row.label" class="facts__row">
              <dt>{{ row.label }}</dt>
              <dd :class="{ muted: row.muted }">{{ row.value }}</dd>
            </div>
          </dl>
        </section>

        <!-- Лента -->
        <section class="card lead__timeline" aria-labelledby="h-timeline">
          <h2 id="h-timeline" class="card__title lead__section-title">История и заметки</h2>
          <form class="note-form" @submit.prevent="addNote">
            <TextArea
              v-model="noteText"
              label="Новая заметка"
              placeholder="Например: «Мама просит звонить после 18:00»"
              :maxlength="NOTE_MAX"
              :rows="2"
              hint="Видна только в админке. Ctrl+Enter — добавить."
              @submit="addNote"
            />
            <div class="row row--end">
              <AppButton type="submit" variant="teal" size="sm" icon="plus" :loading="busy.note" :disabled="!noteText.trim()">
                Добавить заметку
              </AppButton>
            </div>
          </form>

          <ol v-if="events.length" class="timeline">
            <li v-for="{ event, view } in events" :key="event.id" class="tl" :class="`tl--${event.kind}`">
              <span class="tl__icon" aria-hidden="true"><AppIcon :name="view.icon" :size="16" /></span>
              <div class="tl__body">
                <p class="tl__title">
                  {{ view.title }}
                  <span v-if="view.statusFrom || view.statusTo" class="tl__change">
                    <StatusBadge v-if="view.statusFrom" :status="view.statusFrom" aria-hidden="true" />
                    <AppIcon name="arrow-right" :size="14" />
                    <StatusBadge v-if="view.statusTo" :status="view.statusTo" aria-hidden="true" />
                    <span class="sr-only">: {{ statusLabel(view.statusFrom ?? '') }} → {{ statusLabel(view.statusTo ?? '') }}</span>
                  </span>
                  <span v-else-if="view.from || view.to" class="tl__change tl__change--text">
                    {{ view.from }} → {{ view.to }}
                  </span>
                </p>
                <p v-if="view.body" class="tl__note pre-line">{{ view.body }}</p>
                <p class="tl__meta">
                  {{ author(event) }} · <time :datetime="event.created_at">{{ formatWhen(event.created_at) }}</time>
                </p>
              </div>
            </li>
          </ol>
          <p v-else class="muted small">Событий пока нет.</p>
        </section>

        <!-- Удаление -->
        <section v-if="isAdmin" class="card lead__danger" aria-labelledby="h-danger">
          <h2 id="h-danger" class="card__title lead__section-title">Удаление по 152-ФЗ</h2>
          <p class="muted small">
            Только если родитель попросил удалить его персональные данные. Удаление нельзя отменить.
          </p>
          <AppButton variant="danger" size="sm" icon="trash" :loading="busy.remove" @click="removeLead">Удалить заявку</AppButton>
        </section>
      </div>
    </PageState>
  </div>
</template>

<style scoped>
.lead {
  display: grid;
  grid-template-columns: minmax(0, 1.55fr) minmax(300px, 1fr);
  grid-template-areas:
    'contact controls'
    'details controls'
    'timeline danger';
  gap: 16px;
  align-items: start;
}

.lead__contact {
  grid-area: contact;
}

.lead__controls {
  grid-area: controls;
}

.lead__details {
  grid-area: details;
}

.lead__timeline {
  grid-area: timeline;
}

.lead__danger {
  grid-area: danger;
  display: flex;
  flex-direction: column;
  align-items: flex-start;
  gap: 10px;
}

.lead__controls-title,
.lead__section-title {
  margin-bottom: 14px;
}

.contact {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.contact__phone {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.contact__call {
  font-size: 17px;
  min-height: 48px;
}

.contact__method {
  display: flex;
  align-items: center;
  gap: 8px;
  color: var(--muted);
}

.contact__method b {
  color: var(--ink);
  font-weight: 600;
}

.contact__method .icon {
  color: var(--teal);
}

.control-row {
  position: relative;
}

.control-row__busy {
  position: absolute;
  right: 0;
  top: 0;
  font-size: 12.5px;
  color: var(--muted);
}

.trial {
  display: flex;
  flex-direction: column;
  gap: 10px;
  padding-top: 14px;
  border-top: 1px dashed var(--line-2);
}

.facts {
  display: grid;
  gap: 0;
}

.facts__row {
  display: grid;
  grid-template-columns: minmax(140px, 0.8fr) minmax(0, 1.2fr);
  gap: 12px;
  padding: 9px 0;
  border-bottom: 1px solid var(--line);
}

.facts__row:last-child {
  border-bottom: 0;
}

.facts dt {
  color: var(--muted);
  font-size: 14px;
}

.facts dd {
  color: var(--ink);
  overflow-wrap: anywhere;
}

.note-form {
  display: flex;
  flex-direction: column;
  gap: 8px;
  margin-bottom: 18px;
}

.timeline {
  position: relative;
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.timeline::before {
  content: '';
  position: absolute;
  left: 15px;
  top: 8px;
  bottom: 8px;
  width: 2px;
  background: var(--line);
}

.tl {
  position: relative;
  display: grid;
  grid-template-columns: 32px minmax(0, 1fr);
  gap: 12px;
}

.tl__icon {
  position: relative;
  display: grid;
  place-items: center;
  width: 32px;
  height: 32px;
  border-radius: 50%;
  background: #fff;
  border: 2px solid var(--line);
  color: var(--muted);
}

.tl--note .tl__icon {
  border-color: #f0d77a;
  background: var(--sun-50);
  color: var(--sun-ink);
}

.tl--created .tl__icon {
  border-color: var(--teal);
  color: var(--teal);
}

.tl__body {
  padding-top: 5px;
  min-width: 0;
}

.tl__title {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 8px;
  font-weight: 500;
  color: var(--ink);
}

.tl__change {
  display: inline-flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px;
  color: var(--muted);
}

.tl__change--text {
  font-weight: 400;
}

.tl__note {
  margin-top: 6px;
  padding: 10px 12px;
  border-radius: 10px;
  background: var(--sun-50);
  color: var(--ink);
}

.tl__meta {
  margin-top: 4px;
  font-size: 13px;
  color: var(--muted);
}

@media (max-width: 900px) {
  .lead {
    grid-template-columns: minmax(0, 1fr);
    grid-template-areas: 'contact' 'controls' 'details' 'timeline' 'danger';
  }
}

@media (max-width: 560px) {
  .contact__call {
    flex: 1 1 100%;
  }

  .contact__phone :deep(.btn--ghost) {
    flex: 1 1 100%;
  }

  .facts__row {
    grid-template-columns: minmax(0, 1fr);
    gap: 2px;
  }
}
</style>
