// Списки с ручным порядком и флагом «опубликован»: преподаватели, предметы, отзывы, вопросы.
// Перестановка применяется сразу на экране, а на сервер уходит одним запросом после паузы
// (можно нажимать «выше/ниже» несколько раз подряд — с клавиатуры тоже).
import { nextTick, onBeforeUnmount, ref, shallowRef } from 'vue'
import { errorMessage } from '@/api'
import { useLoad } from './forms'
import { toast } from './toast'

interface Item {
  id: number
  published: boolean
}

interface Options<T extends Item> {
  load: () => Promise<T[]>
  reorder: (ids: number[]) => Promise<T[]>
  setPublished: (id: number, published: boolean) => Promise<T>
  /** Вызывается после любого изменения списка (например, обновить кэш справочника). */
  onChange?: (list: T[]) => void
  publishedText?: (item: T) => string
}

const SAVE_DELAY = 500

export function useOrderedList<T extends Item>(options: Options<T>) {
  const items = shallowRef<T[]>([])
  const publishing = ref<number[]>([])
  const reordering = ref(false)

  function setItems(list: T[]) {
    items.value = list
    options.onChange?.(list)
  }

  const { loading, error, run: reload } = useLoad(options.load, setItems)

  let timer: ReturnType<typeof setTimeout> | undefined
  let version = 0

  async function flush() {
    timer = undefined
    const current = ++version
    const ids = items.value.map((item) => item.id)
    reordering.value = true
    try {
      const fresh = await options.reorder(ids)
      if (current === version) setItems(fresh)
    } catch (e) {
      toast.error(`Порядок не сохранился: ${errorMessage(e)}`)
      if (current === version) void reload()
    } finally {
      if (current === version) reordering.value = false
    }
  }

  function move(index: number, delta: -1 | 1) {
    const target = index + delta
    const list = [...items.value]
    if (target < 0 || target >= list.length) return
    const [item] = list.splice(index, 1)
    if (!item) return
    list.splice(target, 0, item)
    items.value = list
    clearTimeout(timer)
    timer = setTimeout(() => void flush(), SAVE_DELAY)

    // Фокус остаётся на кнопке перемещённого пункта (или на соседней, если упёрлись в край).
    void nextTick(() => {
      const atEdge = target === 0 || target === list.length - 1
      const direction = atEdge ? (delta < 0 ? 'down' : 'up') : delta < 0 ? 'up' : 'down'
      document.querySelector<HTMLElement>(`[data-reorder="${item.id}:${direction}"]`)?.focus()
    })
  }

  function replace(updated: T) {
    setItems(items.value.map((item) => (item.id === updated.id ? updated : item)))
  }

  function removeLocal(id: number) {
    setItems(items.value.filter((item) => item.id !== id))
  }

  function append(item: T) {
    setItems([...items.value, item])
  }

  async function togglePublished(item: T) {
    const next = !item.published
    publishing.value = [...publishing.value, item.id]
    try {
      const updated = await options.setPublished(item.id, next)
      replace(updated)
      toast.success(options.publishedText?.(updated) ?? (next ? 'Показывается на сайте' : 'Скрыто с сайта'))
    } catch (e) {
      toast.error(errorMessage(e))
    } finally {
      publishing.value = publishing.value.filter((id) => id !== item.id)
    }
  }

  // Уход со страницы во время паузы — порядок всё равно сохраняем.
  onBeforeUnmount(() => {
    if (timer) {
      clearTimeout(timer)
      void flush()
    }
  })

  return { items, loading, error, reload, move, replace, removeLocal, append, togglePublished, publishing, reordering }
}
