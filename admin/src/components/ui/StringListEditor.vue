<script setup lang="ts">
import { nextTick, ref, watch } from 'vue'
import AppIcon from './AppIcon.vue'
import ReorderButtons from './ReorderButtons.vue'

// Список строк: добавить, удалить, переставить. Пустые строки сервер отбрасывает сам.
const model = defineModel<string[]>({ required: true })

const props = withDefaults(
  defineProps<{
    legend: string
    max: number
    maxlength?: number
    placeholder?: string
    hint?: string
    error?: string
    addLabel?: string
    itemLabel?: string
    multiline?: boolean
  }>(),
  {
    maxlength: undefined,
    placeholder: undefined,
    hint: undefined,
    error: undefined,
    addLabel: 'Добавить пункт',
    itemLabel: 'Пункт',
    multiline: false,
  },
)

let seq = 0
const keys = ref<number[]>(model.value.map(() => ++seq))
const root = ref<HTMLElement>()

// Если список заменили снаружи (сброс формы), ключи строим заново.
watch(model, (value) => {
  if (value.length !== keys.value.length) keys.value = value.map(() => ++seq)
})

function update(index: number, value: string) {
  model.value = model.value.map((item, i) => (i === index ? value : item))
}

function focusItem(key: number) {
  void nextTick(() => root.value?.querySelector<HTMLElement>(`[data-key="${key}"] .control`)?.focus())
}

function add() {
  if (model.value.length >= props.max) return
  const key = ++seq
  keys.value = [...keys.value, key]
  model.value = [...model.value, '']
  focusItem(key)
}

function remove(index: number) {
  keys.value = keys.value.filter((_, i) => i !== index)
  model.value = model.value.filter((_, i) => i !== index)
  const next = keys.value[Math.min(index, keys.value.length - 1)]
  if (next !== undefined) focusItem(next)
}

function move(index: number, delta: -1 | 1) {
  const target = index + delta
  if (target < 0 || target >= model.value.length) return
  const values = [...model.value]
  const ids = [...keys.value]
  ;[values[index], values[target]] = [values[target] as string, values[index] as string]
  ;[ids[index], ids[target]] = [ids[target] as number, ids[index] as number]
  keys.value = ids
  model.value = values
  const key = ids[target]
  void nextTick(() => {
    const atEdge = target === 0 || target === values.length - 1
    const direction = atEdge ? (delta < 0 ? 'down' : 'up') : delta < 0 ? 'up' : 'down'
    root.value?.querySelector<HTMLElement>(`[data-reorder="${key}:${direction}"]`)?.focus()
  })
}
</script>

<template>
  <fieldset ref="root" class="slist">
    <legend class="slist__legend">{{ legend }}</legend>
    <p v-if="hint || $slots.hint" class="slist__hint"><slot name="hint">{{ hint }}</slot></p>
    <ol v-if="model.length" class="slist__items">
      <li v-for="(item, index) in model" :key="keys[index]" class="slist__item" :data-key="keys[index]">
        <span class="slist__num" aria-hidden="true">{{ index + 1 }}</span>
        <div class="slist__input">
          <textarea
            v-if="multiline"
            class="control"
            rows="2"
            :value="item"
            :maxlength="maxlength"
            :placeholder="placeholder"
            :aria-label="`${itemLabel} ${index + 1}`"
            @input="update(index, ($event.target as HTMLTextAreaElement).value)"
          />
          <input
            v-else
            class="control"
            :value="item"
            :maxlength="maxlength"
            :placeholder="placeholder"
            :aria-label="`${itemLabel} ${index + 1}`"
            @input="update(index, ($event.target as HTMLInputElement).value)"
          />
          <span v-if="maxlength && item.length > maxlength * 0.8" class="slist__count tabular">
            {{ item.length }} / {{ maxlength }}
          </span>
        </div>
        <div class="slist__tools">
          <ReorderButtons
            :index="index"
            :count="model.length"
            :item-key="keys[index] ?? index"
            :label="`${itemLabel.toLowerCase()} ${index + 1}`"
            @move="move(index, $event)"
          />
          <button
            type="button"
            class="slist__remove"
            :aria-label="`Удалить: ${itemLabel.toLowerCase()} ${index + 1}`"
            title="Удалить"
            @click="remove(index)"
          >
            <AppIcon name="trash" :size="18" />
          </button>
        </div>
      </li>
    </ol>
    <p v-if="error" class="slist__error">{{ error }}</p>
    <div class="slist__foot">
      <button type="button" class="btn btn--ghost btn--sm" :disabled="model.length >= max" @click="add">
        <AppIcon name="plus" :size="18" />{{ addLabel }}
      </button>
      <span class="slist__limit">{{ model.length }} из {{ max }}</span>
    </div>
  </fieldset>
</template>

<style scoped>
.slist {
  display: flex;
  flex-direction: column;
  gap: 10px;
  min-width: 0;
}

.slist__legend {
  margin-bottom: 4px;
  font-size: 14px;
  font-weight: 600;
  color: var(--ink);
}

.slist__hint {
  margin-top: -4px;
  font-size: 13px;
  color: var(--muted);
}

.slist__items {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.slist__item {
  display: grid;
  grid-template-columns: 28px minmax(0, 1fr) auto;
  align-items: start;
  gap: 8px;
}

.slist__num {
  display: grid;
  place-items: center;
  width: 28px;
  height: 44px;
  font-weight: 700;
  font-size: 14px;
  color: var(--muted);
}

.slist__input {
  position: relative;
}

.slist__input textarea {
  min-height: 64px;
  resize: vertical;
}

.slist__count {
  position: absolute;
  right: 10px;
  bottom: -18px;
  font-size: 12px;
  color: #8a6a00;
}

.slist__tools {
  display: flex;
  gap: 4px;
  padding-top: 4px;
}

.slist__remove {
  display: grid;
  place-items: center;
  width: 36px;
  height: 36px;
  border: 1.5px solid var(--line);
  border-radius: 9px;
  background: #fff;
  color: var(--muted);
}

.slist__remove:hover {
  border-color: var(--danger);
  color: var(--danger-2);
  background: var(--danger-50);
}

.slist__error {
  font-size: 13.5px;
  font-weight: 500;
  color: var(--danger-2);
}

.slist__foot {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-top: 4px;
}

.slist__limit {
  font-size: 13px;
  color: var(--faint);
}

@media (max-width: 560px) {
  .slist__item {
    grid-template-columns: minmax(0, 1fr);
    padding: 10px;
    border: 1px solid var(--line);
    border-radius: 12px;
    background: var(--soft-2);
  }

  .slist__num {
    display: none;
  }

  .slist__tools {
    justify-content: flex-end;
  }

  .slist__count {
    position: static;
    display: block;
    text-align: right;
    margin-top: 4px;
  }

  @media (pointer: coarse) {
    .slist__remove {
      width: 42px;
      height: 42px;
    }
  }
}
</style>
