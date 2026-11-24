<script setup lang="ts">
import { computed, useId, useSlots } from 'vue'

const props = withDefaults(
  defineProps<{
    label?: string
    hint?: string
    error?: string
    required?: boolean
    id?: string
    /** Счётчик символов: текущая длина и предел. */
    count?: number
    max?: number
  }>(),
  { label: undefined, hint: undefined, error: undefined, required: false, id: undefined, count: undefined, max: undefined },
)

const slots = useSlots()
const autoId = useId()
const controlId = computed(() => props.id ?? `f-${autoId}`)
const hintId = computed(() => `${controlId.value}-hint`)
const errorId = computed(() => `${controlId.value}-error`)
const hasHint = computed(() => Boolean(props.hint || slots.hint))
const describedBy = computed(
  () => [props.error ? errorId.value : '', hasHint.value ? hintId.value : ''].filter(Boolean).join(' ') || undefined,
)
const showCounter = computed(() => props.max !== undefined && props.count !== undefined)
const counterTone = computed(() => {
  if (props.max === undefined || props.count === undefined) return ''
  if (props.count > props.max) return 'is-over'
  return props.count >= props.max * 0.9 ? 'is-near' : ''
})
</script>

<template>
  <div class="field">
    <div v-if="label || $slots.label" class="field__top">
      <label :for="controlId" class="field__label">
        <slot name="label">{{ label }}</slot>
        <span v-if="required" class="field__req" aria-hidden="true">*</span>
      </label>
      <slot name="aside" />
    </div>
    <slot :id="controlId" :described-by="describedBy" :invalid="Boolean(error)" />
    <p v-if="error" :id="errorId" class="field__error">{{ error }}</p>
    <div v-if="hasHint || showCounter" class="field__meta">
      <p v-if="hasHint" :id="hintId" class="field__hint">
        <slot name="hint">{{ hint }}</slot>
      </p>
      <span v-if="showCounter" class="field__counter" :class="counterTone">
        {{ count }} / {{ max }}<span class="sr-only"> символов</span>
      </span>
    </div>
  </div>
</template>

<style scoped>
.field {
  display: flex;
  flex-direction: column;
  gap: 6px;
  min-width: 0;
}

.field__top {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 12px;
}

.field__label {
  font-size: 14px;
  font-weight: 600;
  color: var(--ink);
}

.field__req {
  margin-left: 3px;
  color: var(--danger);
}

.field__meta {
  display: flex;
  align-items: flex-start;
  gap: 12px;
}

.field__hint {
  font-size: 13px;
  line-height: 1.45;
  color: var(--muted);
}

.field__error {
  font-size: 13.5px;
  font-weight: 500;
  color: var(--danger-2);
}

.field__counter {
  margin-left: auto;
  font-size: 12.5px;
  color: var(--faint);
  font-variant-numeric: tabular-nums;
  white-space: nowrap;
}

.field__counter.is-near {
  color: #8a6a00;
}

.field__counter.is-over {
  color: var(--danger-2);
  font-weight: 600;
}
</style>
