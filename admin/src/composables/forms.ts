import { computed, onBeforeUnmount, onMounted, ref, type Ref } from 'vue'
import { onBeforeRouteLeave, onBeforeRouteUpdate } from 'vue-router'
import { ApiError, errorMessage, fieldErrorsOf, isAbort, type FieldErrors } from '@/api'
import { confirmAction } from './confirm'
import { toast } from './toast'

export function clone<T>(value: T): T {
  return JSON.parse(JSON.stringify(value)) as T
}

/** Сообщения сервера (`errors.field`) → одна строка под полем. «— не больше 8 пунктов» → «Не больше 8 пунктов». */
export function formatFieldError(messages: string[] | undefined): string {
  if (!messages?.length) return ''
  return messages
    .map((message) => message.replace(/^[—–-]\s*/, ''))
    .map((message) => message.charAt(0).toUpperCase() + message.slice(1))
    .join('. ')
}

/**
 * Состояние формы: копия данных, признак изменений (по снимку), ошибки полей с сервера, флаг сохранения.
 * submit() показывает тост с общей ошибкой и раскладывает ошибки по полям.
 */
export function useForm<T extends object>(initial: T) {
  const form = ref(clone(initial)) as Ref<T>
  const snapshot = ref(JSON.stringify(initial))
  const errors = ref<FieldErrors>({})
  /** Общее сообщение последней неудачной отправки (для показа внутри модального окна). */
  const failure = ref('')
  const saving = ref(false)
  const dirty = computed(() => JSON.stringify(form.value) !== snapshot.value)

  function reset(value: T) {
    form.value = clone(value)
    snapshot.value = JSON.stringify(form.value)
    errors.value = {}
    failure.value = ''
  }

  async function submit<R>(action: () => Promise<R>, success?: string): Promise<R | undefined> {
    saving.value = true
    errors.value = {}
    failure.value = ''
    try {
      const result = await action()
      if (success) toast.success(success)
      return result
    } catch (error) {
      errors.value = fieldErrorsOf(error)
      failure.value = errorMessage(error)
      toast.error(failure.value)
      return undefined
    } finally {
      saving.value = false
    }
  }

  const error = (key: string) => formatFieldError(errors.value[key])

  return { form, dirty, errors, failure, saving, reset, submit, error }
}

/** Загрузка данных страницы: loading / error / notFound и повтор. Устаревшие ответы отбрасываются. */
export function useLoad<T>(loader: (signal: AbortSignal) => Promise<T>, onData: (value: T) => void) {
  const loading = ref(true)
  const error = ref('')
  const notFound = ref(false)
  let controller: AbortController | undefined

  async function run() {
    controller?.abort()
    const current = new AbortController()
    controller = current
    loading.value = true
    error.value = ''
    notFound.value = false
    try {
      const value = await loader(current.signal)
      if (!current.signal.aborted) onData(value)
    } catch (e) {
      if (isAbort(e) || current.signal.aborted) return
      notFound.value = e instanceof ApiError && e.status === 404
      error.value = errorMessage(e)
    } finally {
      if (controller === current) loading.value = false
    }
  }

  onBeforeUnmount(() => controller?.abort())
  return { loading, error, notFound, run }
}

/** Предупреждение при уходе со страницы с несохранёнными изменениями (переход внутри админки и закрытие вкладки). */
export function useUnsavedGuard(isDirty: () => boolean): void {
  const ask = () =>
    confirmAction({
      title: 'Уйти без сохранения?',
      message: 'На этой странице есть несохранённые изменения — они пропадут.',
      confirmText: 'Уйти без сохранения',
      cancelText: 'Остаться',
      danger: true,
    })

  onBeforeRouteLeave(() => (isDirty() ? ask() : true))
  onBeforeRouteUpdate((to, from) => (to.path !== from.path && isDirty() ? ask() : true))

  const onBeforeUnload = (event: BeforeUnloadEvent) => {
    if (!isDirty()) return
    event.preventDefault()
    event.returnValue = ''
  }
  onMounted(() => window.addEventListener('beforeunload', onBeforeUnload))
  onBeforeUnmount(() => window.removeEventListener('beforeunload', onBeforeUnload))
}
