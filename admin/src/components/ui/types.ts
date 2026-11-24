export interface SelectOption<T> {
  value: T
  label: string
  disabled?: boolean
}

export interface ChipOption {
  value: number
  label: string
  /** Приглушённая пометка, например «скрыт». */
  note?: string
}

/** Поле в повторяющемся блоке (ObjectListEditor). */
export interface ListField<K extends string = string> {
  key: K
  label: string
  type?: 'text' | 'textarea' | 'select'
  maxlength?: number
  required?: boolean
  placeholder?: string
  hint?: string
  options?: SelectOption<string>[]
  /** Занять всю ширину строки. */
  wide?: boolean
  rows?: number
}
