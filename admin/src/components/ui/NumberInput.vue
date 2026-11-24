<script setup lang="ts">
import FormField from './FormField.vue'

const model = defineModel<number | null>({ required: true })

withDefaults(
  defineProps<{
    label?: string
    hint?: string
    error?: string
    required?: boolean
    min?: number
    max?: number
    step?: number
    suffix?: string
    placeholder?: string
  }>(),
  {
    label: undefined,
    hint: undefined,
    error: undefined,
    required: false,
    min: undefined,
    max: undefined,
    step: 1,
    suffix: undefined,
    placeholder: undefined,
  },
)

function onInput(event: Event) {
  const raw = (event.target as HTMLInputElement).value.trim()
  model.value = raw === '' ? null : Number(raw)
}
</script>

<template>
  <FormField v-slot="{ id, describedBy, invalid }" :label="label" :hint="hint" :error="error" :required="required">
    <div class="num" :class="{ 'num--suffix': suffix }">
      <input
        :id="id"
        class="control tabular"
        type="number"
        inputmode="numeric"
        :value="model ?? ''"
        :min="min"
        :max="max"
        :step="step"
        :placeholder="placeholder"
        :required="required"
        :aria-describedby="describedBy"
        :aria-invalid="invalid || undefined"
        @input="onInput"
      />
      <span v-if="suffix" class="num__suffix" aria-hidden="true">{{ suffix }}</span>
    </div>
  </FormField>
</template>

<style scoped>
.num {
  position: relative;
  max-width: 240px;
}

.num--suffix .control {
  padding-right: 44px;
}

.num__suffix {
  position: absolute;
  right: 14px;
  top: 50%;
  transform: translateY(-50%);
  color: var(--muted);
  font-weight: 600;
  pointer-events: none;
}
</style>
