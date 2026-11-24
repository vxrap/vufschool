<script setup lang="ts" generic="T extends Record<keyof T, string>">
import { nextTick, ref } from 'vue'
import AppIcon from './AppIcon.vue'
import ReorderButtons from './ReorderButtons.vue'
import SelectInput from './SelectInput.vue'
import TextArea from './TextArea.vue'
import TextInput from './TextInput.vue'
import type { ListField } from './types'

// Повторяющийся блок: список объектов с одинаковыми полями (регалии, шаги, строки цен…).
const model = defineModel<T[]>({ required: true })

const props = withDefaults(
  defineProps<{
    legend: string
    fields: ListField<keyof T & string>[]
    max: number
    itemLabel: string
    addLabel: string
    blank: () => T
    hint?: string
    error?: string
    /** Поле, значение которого показывать в заголовке пункта. */
    titleKey?: keyof T & string
  }>(),
  { hint: undefined, error: undefined, titleKey: undefined },
)

// Стабильные ключи по объекту: поля правятся на месте, объект остаётся тем же.
let seq = 0
const ids = new WeakMap<object, number>()
function keyOf(item: T): number {
  let id = ids.get(item)
  if (id === undefined) {
    id = ++seq
    ids.set(item, id)
  }
  return id
}

const root = ref<HTMLElement>()

function setField(item: T, key: string, value: string | null) {
  ;(item as Record<string, string>)[key] = value ?? ''
}

function add() {
  if (model.value.length >= props.max) return
  const item = props.blank()
  model.value = [...model.value, item]
  void nextTick(() => {
    const last = root.value?.querySelector<HTMLElement>('.olist__item:last-child .control')
    last?.focus()
  })
}

function remove(index: number) {
  model.value = model.value.filter((_, i) => i !== index)
}

function move(index: number, delta: -1 | 1) {
  const target = index + delta
  if (target < 0 || target >= model.value.length) return
  const items = [...model.value]
  const [item] = items.splice(index, 1)
  if (!item) return
  items.splice(target, 0, item)
  model.value = items
  const key = keyOf(item)
  void nextTick(() => {
    const atEdge = target === 0 || target === items.length - 1
    const direction = atEdge ? (delta < 0 ? 'down' : 'up') : delta < 0 ? 'up' : 'down'
    root.value?.querySelector<HTMLElement>(`[data-reorder="${key}:${direction}"]`)?.focus()
  })
}

function itemTitle(item: T, index: number): string {
  const extra = props.titleKey ? String(item[props.titleKey] ?? '').trim() : ''
  return extra ? `${index + 1}. ${extra}` : `${props.itemLabel} ${index + 1}`
}

function stringOptions(field: ListField) {
  return (field.options ?? []) as { value: string; label: string }[]
}
</script>

<template>
  <fieldset ref="root" class="olist">
    <legend class="olist__legend">{{ legend }}</legend>
    <p v-if="hint || $slots.hint" class="olist__hint"><slot name="hint">{{ hint }}</slot></p>
    <ol v-if="model.length" class="olist__items">
      <li v-for="(item, index) in model" :key="keyOf(item)" class="olist__item">
        <div class="olist__head">
          <span class="olist__title">{{ itemTitle(item, index) }}</span>
          <ReorderButtons
            :index="index"
            :count="model.length"
            :item-key="keyOf(item)"
            :label="`${itemLabel.toLowerCase()} ${index + 1}`"
            @move="move(index, $event)"
          />
          <button
            type="button"
            class="olist__remove"
            :aria-label="`Удалить: ${itemLabel.toLowerCase()} ${index + 1}`"
            title="Удалить"
            @click="remove(index)"
          >
            <AppIcon name="trash" :size="18" />
          </button>
        </div>
        <div class="olist__fields">
          <div
            v-for="field in fields"
            :key="field.key"
            class="olist__field"
            :class="{ 'is-wide': field.wide || field.type === 'textarea' }"
          >
            <TextArea
              v-if="field.type === 'textarea'"
              :model-value="item[field.key] ?? ''"
              :label="field.label"
              :maxlength="field.maxlength"
              :required="field.required"
              :placeholder="field.placeholder"
              :hint="field.hint"
              :rows="field.rows ?? 2"
              @update:model-value="setField(item, field.key, $event)"
            />
            <div v-else-if="field.type === 'select'" class="olist__select">
              <SelectInput
                :model-value="item[field.key] ?? ''"
                :options="stringOptions(field)"
                :label="field.label"
                :hint="field.hint"
                @update:model-value="setField(item, field.key, $event)"
              />
              <span v-if="$slots.preview" class="olist__preview">
                <slot name="preview" :field="field.key" :value="item[field.key] ?? ''" />
              </span>
            </div>
            <TextInput
              v-else
              :model-value="item[field.key] ?? ''"
              :label="field.label"
              :maxlength="field.maxlength"
              :counter="Boolean(field.maxlength)"
              :required="field.required"
              :placeholder="field.placeholder"
              :hint="field.hint"
              @update:model-value="setField(item, field.key, $event)"
            />
          </div>
        </div>
      </li>
    </ol>
    <p v-if="error" class="olist__error">{{ error }}</p>
    <div class="olist__foot">
      <button type="button" class="btn btn--ghost btn--sm" :disabled="model.length >= max" @click="add">
        <AppIcon name="plus" :size="18" />{{ addLabel }}
      </button>
      <span class="olist__limit">{{ model.length }} из {{ max }}</span>
    </div>
  </fieldset>
</template>

<style scoped>
.olist {
  display: flex;
  flex-direction: column;
  gap: 10px;
  min-width: 0;
}

.olist__legend {
  margin-bottom: 4px;
  font-size: 14px;
  font-weight: 600;
  color: var(--ink);
}

.olist__hint {
  margin-top: -4px;
  font-size: 13px;
  color: var(--muted);
}

.olist__items {
  display: flex;
  flex-direction: column;
  gap: 12px;
}

.olist__item {
  padding: 14px 16px 16px;
  border: 1px solid var(--line);
  border-radius: 14px;
  background: var(--soft-2);
}

.olist__head {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: 12px;
}

.olist__title {
  flex: 1;
  min-width: 0;
  font-weight: 700;
  font-size: 14.5px;
  color: var(--ink);
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.olist__remove {
  display: grid;
  place-items: center;
  width: 36px;
  height: 36px;
  border: 1.5px solid var(--line);
  border-radius: 9px;
  background: #fff;
  color: var(--muted);
}

.olist__remove:hover {
  border-color: var(--danger);
  color: var(--danger-2);
  background: var(--danger-50);
}

.olist__fields {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 12px 14px;
}

.olist__field.is-wide {
  grid-column: 1 / -1;
}

.olist__select {
  display: flex;
  align-items: flex-end;
  gap: 10px;
}

.olist__select > :first-child {
  flex: 1;
  min-width: 0;
}

.olist__preview {
  display: grid;
  place-items: center;
  flex: none;
  width: 44px;
  height: 44px;
  border-radius: 10px;
  background: var(--teal);
  color: #fff;
}

.olist__error {
  font-size: 13.5px;
  font-weight: 500;
  color: var(--danger-2);
}

.olist__foot {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-top: 4px;
}

.olist__limit {
  font-size: 13px;
  color: var(--faint);
}

@media (max-width: 640px) {
  .olist__item {
    padding: 12px;
  }

  .olist__fields {
    grid-template-columns: minmax(0, 1fr);
  }
}
</style>
