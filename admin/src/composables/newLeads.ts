// Счётчик новых заявок для бейджа в меню: обновляется раз в минуту, пока вкладка видна.
import { ref } from 'vue'
import { api } from '@/api'

const INTERVAL = 60_000

export const newLeadsCount = ref<number | null>(null)

let timer: ReturnType<typeof setInterval> | undefined
let lastFetch = 0
let inFlight: Promise<void> | null = null

export function refreshNewLeads(): Promise<void> {
  return (inFlight ??= api.leads
    .list({ status: 'new', per: 1 }, undefined, true)
    .then((page) => {
      newLeadsCount.value = page.meta.total
      lastFetch = Date.now()
    })
    .catch(() => {
      /* бейдж не критичен: при ошибке оставляем прошлое значение */
    })
    .finally(() => {
      inFlight = null
    }))
}

function onVisibility() {
  if (document.visibilityState === 'visible' && Date.now() - lastFetch > INTERVAL / 2) void refreshNewLeads()
}

export function startNewLeadsPolling(): void {
  stopNewLeadsPolling()
  void refreshNewLeads()
  timer = setInterval(() => {
    if (document.visibilityState === 'visible') void refreshNewLeads()
  }, INTERVAL)
  document.addEventListener('visibilitychange', onVisibility)
}

export function stopNewLeadsPolling(): void {
  if (timer) clearInterval(timer)
  timer = undefined
  document.removeEventListener('visibilitychange', onVisibility)
}
