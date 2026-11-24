<script setup lang="ts">
const model = defineModel<boolean>({ required: true })

withDefaults(
  defineProps<{
    label?: string
    /** Подпись для скринридера, если видимой подписи нет (например, в строке списка). */
    ariaLabel?: string
    hint?: string
    disabled?: boolean
    busy?: boolean
  }>(),
  { label: undefined, ariaLabel: undefined, hint: undefined, disabled: false, busy: false },
)
</script>

<template>
  <button
    type="button"
    role="switch"
    class="switch"
    :class="{ 'is-on': model, 'is-busy': busy }"
    :aria-checked="model"
    :aria-label="ariaLabel"
    :aria-busy="busy || undefined"
    :disabled="disabled || busy"
    @click="model = !model"
  >
    <span class="switch__track" aria-hidden="true"><span class="switch__thumb" /></span>
    <span v-if="label || hint" class="switch__text">
      <span v-if="label" class="switch__label">{{ label }}</span>
      <span v-if="hint" class="switch__hint">{{ hint }}</span>
    </span>
  </button>
</template>

<style scoped>
.switch {
  display: inline-flex;
  align-items: flex-start;
  gap: 12px;
  padding: 2px 0;
  border: 0;
  background: transparent;
  text-align: left;
  border-radius: 8px;
}

.switch:disabled {
  cursor: not-allowed;
}

.switch.is-busy {
  cursor: progress;
}

.switch__track {
  position: relative;
  flex: none;
  width: 42px;
  height: 24px;
  border-radius: 999px;
  background: var(--line-2);
  transition: background-color 0.15s;
}

.switch:hover:not(:disabled) .switch__track {
  background: #b3c5c1;
}

.switch.is-on .switch__track {
  background: var(--teal);
}

.switch.is-on:hover:not(:disabled) .switch__track {
  background: var(--teal-2);
}

.switch__thumb {
  position: absolute;
  top: 3px;
  left: 3px;
  width: 18px;
  height: 18px;
  border-radius: 50%;
  background: #fff;
  box-shadow: 0 1px 2px rgba(15, 42, 54, 0.25);
  transition: transform 0.15s;
}

.switch.is-on .switch__thumb {
  transform: translateX(18px);
}

.switch.is-busy .switch__thumb {
  opacity: 0.6;
}

.switch__text {
  display: flex;
  flex-direction: column;
  gap: 2px;
  padding-top: 1px;
}

.switch__label {
  font-size: 15px;
  font-weight: 500;
  color: var(--ink);
}

.switch__hint {
  font-size: 13px;
  color: var(--muted);
  line-height: 1.45;
}
</style>
