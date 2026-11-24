<script setup lang="ts">
import AppIcon from './AppIcon.vue'
import type { ChipOption } from './types'

const model = defineModel<number[]>({ required: true })

defineProps<{
  legend: string
  options: ChipOption[]
  hint?: string
  error?: string
  emptyText?: string
}>()

function toggle(value: number, checked: boolean) {
  const rest = model.value.filter((item) => item !== value)
  model.value = checked ? [...rest, value] : rest
}
</script>

<template>
  <fieldset class="chips-field">
    <legend class="chips-field__legend">{{ legend }}</legend>
    <p v-if="!options.length" class="chips-field__empty">{{ emptyText ?? 'Список пуст' }}</p>
    <div v-else class="chips">
      <label v-for="option in options" :key="option.value" class="chip" :class="{ 'is-on': model.includes(option.value) }">
        <input
          type="checkbox"
          class="sr-only"
          :checked="model.includes(option.value)"
          @change="toggle(option.value, ($event.target as HTMLInputElement).checked)"
        />
        <AppIcon v-if="model.includes(option.value)" name="check" :size="16" />
        <span>{{ option.label }}</span>
        <small v-if="option.note">{{ option.note }}</small>
      </label>
    </div>
    <p v-if="error" class="chips-field__error">{{ error }}</p>
    <p v-if="hint" class="chips-field__hint">{{ hint }}</p>
  </fieldset>
</template>

<style scoped>
.chips-field {
  display: flex;
  flex-direction: column;
  gap: 8px;
}

.chips-field__legend {
  margin-bottom: 8px;
  font-size: 14px;
  font-weight: 600;
  color: var(--ink);
}

.chips {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}

.chip {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  min-height: 40px;
  padding: 0 14px;
  border-radius: 10px;
  border: 1.5px solid var(--line-2);
  background: #fff;
  font-size: 15px;
  font-weight: 500;
  color: var(--ink);
  cursor: pointer;
  user-select: none;
  transition:
    background-color 0.15s,
    border-color 0.15s;
}

.chip:hover {
  border-color: var(--teal);
}

.chip.is-on {
  background: var(--teal);
  border-color: var(--teal);
  color: #fff;
}

.chip:has(input:focus-visible) {
  outline: 3px solid var(--teal);
  outline-offset: 2px;
}

.chip small {
  font-size: 12px;
  opacity: 0.75;
}

.chips-field__empty,
.chips-field__hint {
  font-size: 13px;
  color: var(--muted);
}

.chips-field__error {
  font-size: 13.5px;
  font-weight: 500;
  color: var(--danger-2);
}
</style>
