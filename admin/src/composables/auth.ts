import { computed, reactive } from 'vue'
import { api, errorMessage, setExpectedUser } from '@/api'
import { forgetLeadsQuery } from '@/navigation'
import type { User } from '@/types'
import { resetCatalog } from './catalog'
import { newLeadsCount, stopNewLeadsPolling } from './newLeads'

type BootState = 'idle' | 'loading' | 'ready' | 'error'

export const auth = reactive({
  user: null as User | null,
  state: 'idle' as BootState,
  error: '',
})

export const isAdmin = computed(() => auth.user?.role === 'admin')

let boot: Promise<void> | null = null

/** Первичная проверка сессии (один раз; повторно — после ошибки сети). */
export function initSession(): Promise<void> {
  if (boot && auth.state !== 'error') return boot
  auth.state = 'loading'
  auth.error = ''
  const pending = api.session
    .get()
    .then((session) => {
      auth.user = session.user
      setExpectedUser(session.user?.id ?? null)
      auth.state = 'ready'
    })
    .catch((error: unknown) => {
      auth.error = errorMessage(error, 'Не удалось связаться с сервером.')
      auth.state = 'error'
    })
  boot = pending
  return pending
}

export async function login(email: string, password: string): Promise<void> {
  auth.user = await api.session.login(email, password)
  setExpectedUser(auth.user.id)
  auth.state = 'ready'
}

export async function logout(): Promise<void> {
  try {
    await api.session.logout()
  } finally {
    clearUser()
  }
}

/** Выход или чужая сессия: забываем пользователя и всё, что осталось от его работы во вкладке. */
export function clearUser(): void {
  auth.user = null
  setExpectedUser(null)
  stopNewLeadsPolling()
  newLeadsCount.value = null
  forgetLeadsQuery()
  resetCatalog()
}

export function updateCurrentUser(user: User): void {
  if (auth.user && auth.user.id === user.id) auth.user = user
}
