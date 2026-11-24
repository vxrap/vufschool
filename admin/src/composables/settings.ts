// Страницы настроек сайта: одна загрузка GET /settings, несколько независимых разделов.
// Каждый раздел хранит свою копию полей и при сохранении шлёт PATCH только своих полей.
import { computed, reactive, ref, shallowRef, type Ref } from 'vue'
import { api, errorMessage, fieldErrorsOf, type FieldErrors } from '@/api'
import type { Settings, SettingsField, SettingsPatch } from '@/types'
import { clone, formatFieldError, useLoad } from './forms'
import { toast } from './toast'

interface SectionEntry {
  reset: (settings: Settings) => void
  isDirty: () => boolean
}

export function useSettingsPage() {
  const settings = shallowRef<Settings | null>(null)
  const sections: SectionEntry[] = []

  const loader = useLoad(
    () => api.settings.get(),
    (value) => {
      settings.value = value
      sections.forEach((section) => section.reset(value))
    },
  )

  function section<K extends SettingsField>(keys: readonly K[], successMessage = 'Сохранено') {
    const form = ref({}) as Ref<Pick<Settings, K>>
    const snapshot = ref('')
    const errors = ref<FieldErrors>({})
    const saving = ref(false)
    const dirty = computed(() => snapshot.value !== '' && JSON.stringify(form.value) !== snapshot.value)

    function reset(from: Settings) {
      const picked = {} as Pick<Settings, K>
      for (const key of keys) picked[key] = clone(from[key])
      form.value = picked
      snapshot.value = JSON.stringify(picked)
      errors.value = {}
    }

    async function save(extra: SettingsPatch = {}): Promise<boolean> {
      saving.value = true
      errors.value = {}
      try {
        const updated = await api.settings.update({ ...clone(form.value), ...extra })
        settings.value = updated
        reset(updated)
        toast.success(successMessage)
        return true
      } catch (error) {
        errors.value = fieldErrorsOf(error)
        toast.error(errorMessage(error))
        return false
      } finally {
        saving.value = false
      }
    }

    function discard() {
      if (settings.value) reset(settings.value)
    }

    const error = (key: K | string) => formatFieldError(errors.value[key])

    sections.push({ reset, isDirty: () => dirty.value })
    if (settings.value) reset(settings.value)
    return reactive({ form, dirty, errors, saving, save, discard, error })
  }

  const anyDirty = () => sections.some((section) => section.isDirty())

  return { settings, loader, section, anyDirty }
}
