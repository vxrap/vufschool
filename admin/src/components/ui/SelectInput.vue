<script setup lang="ts" generic="V extends string | number | null">
import AppIcon from './AppIcon.vue'
import FormField from './FormField.vue'
import type { SelectOption } from './types'

const model = defineModel<V>({ required: true })

withDefaults(
  defineProps<{
    options: SelectOption<V>[]
    label?: string
    hint?: string
    error?: string
    required?: boolean
    id?: string
    disabled?: boolean
    /** Подпись для скринридера, если видимой подписи нет. */
    ariaLabel?: string
    compact?: boolean
  }>(),
  {
    label: undefined,
    hint: undefined,
    error: undefined,
    required: false,
    id: undefined,
    disabled: false,
    ariaLabel: undefined,
    compact: false,
  },
)
</script>

<template>
  <FormField :id="id" v-slot="{ id: controlId, describedBy, invalid }" :label="label" :hint="hint" :error="error" :required="required">
    <div class="select" :class="{ 'select--compact': compact }">
      <select
        :id="controlId"
        v-model="model"
        class="control"
        :disabled="disabled"
        :required="required"
        :aria-label="ariaLabel"
        :aria-describedby="describedBy"
        :aria-invalid="invalid || undefined"
      >
        <option v-for="option in options" :key="String(option.value)" :value="option.value" :disabled="option.disabled">
          {{ option.label }}
        </option>
      </select>
      <AppIcon name="chevron-down" class="select__chevron" :size="18" />
    </div>
  </FormField>
</template>

<style scoped>
.select {
  position: relative;
}

.select__chevron {
  position: absolute;
  right: 12px;
  top: 50%;
  transform: translateY(-50%);
  color: var(--muted);
  pointer-events: none;
}

.select--compact .control {
  min-height: 40px;
  padding-top: 7px;
  padding-bottom: 7px;
  font-size: 15px;
}
</style>
