<script setup lang="ts" generic="V extends string | number">
import { useId } from 'vue'

const model = defineModel<V>({ required: true })

defineProps<{
  legend: string
  options: { value: V; label: string; hint?: string }[]
  error?: string
  columns?: number
}>()

const name = `r-${useId()}`
</script>

<template>
  <fieldset class="radios-field">
    <legend class="radios-field__legend">{{ legend }}</legend>
    <div class="radios" :class="{ 'radios--one': columns === 1 }">
      <label v-for="option in options" :key="String(option.value)" class="radio">
        <input v-model="model" type="radio" :name="name" :value="option.value" />
        <span class="radio__box">
          <span class="radio__label">{{ option.label }}</span>
          <small v-if="option.hint">{{ option.hint }}</small>
        </span>
      </label>
    </div>
    <p v-if="error" class="radios-field__error">{{ error }}</p>
  </fieldset>
</template>

<style scoped>
.radios-field__legend {
  margin-bottom: 8px;
  font-size: 14px;
  font-weight: 600;
  color: var(--ink);
}

.radios {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 8px;
}

.radios--one {
  grid-template-columns: minmax(0, 1fr);
}

@media (max-width: 480px) {
  .radios {
    grid-template-columns: minmax(0, 1fr);
  }
}

.radio {
  position: relative;
}

.radio input {
  position: absolute;
  inset: 0;
  opacity: 0;
  margin: 0;
}

.radio__box {
  display: flex;
  flex-direction: column;
  justify-content: center;
  gap: 2px;
  min-height: 48px;
  padding: 10px 14px 10px 42px;
  border: 1.5px solid var(--line-2);
  border-radius: 12px;
  font-size: 15px;
  font-weight: 500;
  color: var(--ink);
  cursor: pointer;
  position: relative;
}

.radio__box::before {
  content: '';
  position: absolute;
  left: 14px;
  top: 50%;
  width: 18px;
  height: 18px;
  margin-top: -9px;
  border-radius: 50%;
  border: 2px solid var(--line-2);
  background: #fff;
}

.radio__box small {
  font-size: 13px;
  font-weight: 400;
  color: var(--muted);
}

.radio:hover .radio__box {
  border-color: var(--teal);
}

.radio input:checked + .radio__box {
  border-color: var(--teal);
  background: var(--teal-50);
}

.radio input:checked + .radio__box::before {
  border: 5px solid var(--teal);
}

.radio input:focus-visible + .radio__box {
  outline: 3px solid var(--teal);
  outline-offset: 2px;
}

.radios-field__error {
  margin-top: 6px;
  font-size: 13.5px;
  font-weight: 500;
  color: var(--danger-2);
}
</style>
