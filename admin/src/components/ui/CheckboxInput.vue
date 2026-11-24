<script setup lang="ts">
import AppIcon from './AppIcon.vue'

const model = defineModel<boolean>({ required: true })

withDefaults(defineProps<{ label: string; hint?: string; disabled?: boolean }>(), {
  hint: undefined,
  disabled: false,
})
</script>

<template>
  <label class="check" :class="{ 'is-disabled': disabled }">
    <input v-model="model" type="checkbox" class="check__input" :disabled="disabled" />
    <span class="check__box" aria-hidden="true"><AppIcon name="check" :size="14" /></span>
    <span class="check__text">
      <span class="check__label">{{ label }}</span>
      <span v-if="hint || $slots.hint" class="check__hint"><slot name="hint">{{ hint }}</slot></span>
    </span>
  </label>
</template>

<style scoped>
.check {
  position: relative;
  display: inline-flex;
  align-items: flex-start;
  gap: 10px;
  cursor: pointer;
  min-height: 24px;
}

.check.is-disabled {
  cursor: not-allowed;
  opacity: 0.6;
}

.check__input {
  position: absolute;
  opacity: 0;
  width: 20px;
  height: 20px;
  margin: 0;
}

.check__box {
  display: grid;
  place-items: center;
  flex: none;
  width: 20px;
  height: 20px;
  margin-top: 1px;
  border-radius: 6px;
  border: 2px solid var(--line-2);
  background: #fff;
  color: transparent;
  transition:
    background-color 0.15s,
    border-color 0.15s;
}

.check__box .icon {
  stroke-width: 3;
}

.check:hover .check__box {
  border-color: var(--teal);
}

.check__input:checked + .check__box {
  background: var(--teal);
  border-color: var(--teal);
  color: #fff;
}

.check__input:focus-visible + .check__box {
  outline: 3px solid var(--teal);
  outline-offset: 2px;
}

.check__text {
  display: flex;
  flex-direction: column;
  gap: 2px;
}

.check__label {
  font-size: 15px;
  font-weight: 500;
  color: var(--ink);
}

.check__hint {
  font-size: 13px;
  color: var(--muted);
  line-height: 1.45;
}
</style>
