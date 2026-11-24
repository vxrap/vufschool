import { shallowRef } from 'vue'

export type ToastTone = 'success' | 'error' | 'info'

export interface Toast {
  id: number
  tone: ToastTone
  message: string
}

const DURATION: Record<ToastTone, number> = { success: 3500, info: 5000, error: 8000 }

let nextId = 1
const timers = new Map<number, ReturnType<typeof setTimeout>>()

export const toasts = shallowRef<Toast[]>([])

function push(tone: ToastTone, message: string): number {
  // Одинаковое сообщение подряд не дублируем — продлеваем показ.
  const existing = toasts.value.find((t) => t.message === message && t.tone === tone)
  if (existing) {
    schedule(existing.id, tone)
    return existing.id
  }
  const id = nextId++
  toasts.value = [...toasts.value.slice(-3), { id, tone, message }]
  schedule(id, tone)
  return id
}

function schedule(id: number, tone: ToastTone) {
  clearTimeout(timers.get(id))
  timers.set(
    id,
    setTimeout(() => dismiss(id), DURATION[tone]),
  )
}

export function dismiss(id: number): void {
  clearTimeout(timers.get(id))
  timers.delete(id)
  toasts.value = toasts.value.filter((t) => t.id !== id)
}

export function pauseToast(id: number): void {
  clearTimeout(timers.get(id))
}

export function resumeToast(id: number): void {
  const toast = toasts.value.find((t) => t.id === id)
  if (toast) schedule(id, toast.tone)
}

export const toast = {
  success: (message: string) => push('success', message),
  error: (message: string) => push('error', message),
  info: (message: string) => push('info', message),
}
