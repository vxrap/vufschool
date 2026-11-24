import { shallowRef } from 'vue'

export interface ConfirmOptions {
  title: string
  message?: string
  /** Дополнительные абзацы под основным текстом. */
  details?: string[]
  confirmText?: string
  cancelText?: string
  /** Опасное действие: красная кнопка подтверждения. */
  danger?: boolean
}

interface ConfirmRequest extends ConfirmOptions {
  resolve: (ok: boolean) => void
}

export const confirmRequest = shallowRef<ConfirmRequest | null>(null)

/** Открывает диалог подтверждения; промис разрешается true/false. */
export function confirmAction(options: ConfirmOptions): Promise<boolean> {
  confirmRequest.value?.resolve(false)
  return new Promise((resolve) => {
    confirmRequest.value = { ...options, resolve }
  })
}

export function settleConfirm(ok: boolean): void {
  const request = confirmRequest.value
  confirmRequest.value = null
  request?.resolve(ok)
}
