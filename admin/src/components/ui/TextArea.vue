<script setup lang="ts">
import { nextTick, onMounted, ref, watch } from 'vue'
import FormField from './FormField.vue'

const model = defineModel<string>({ required: true })

const props = withDefaults(
  defineProps<{
    label?: string
    hint?: string
    error?: string
    required?: boolean
    id?: string
    placeholder?: string
    maxlength?: number
    /** Показывать счётчик (по умолчанию — если задан maxlength). */
    counter?: boolean
    rows?: number
    autosize?: boolean
    mono?: boolean
    disabled?: boolean
  }>(),
  {
    label: undefined,
    hint: undefined,
    error: undefined,
    required: false,
    id: undefined,
    placeholder: undefined,
    maxlength: undefined,
    counter: true,
    rows: 3,
    autosize: true,
    mono: false,
    disabled: false,
  },
)

const emit = defineEmits<{ submit: [] }>()
const area = ref<HTMLTextAreaElement>()

// Высота по содержимому (через CSSOM — не нарушает CSP).
function resize() {
  const el = area.value
  if (!props.autosize || !el) return
  el.style.height = 'auto'
  el.style.height = `${el.scrollHeight + 3}px`
}

watch(model, () => void nextTick(resize))
onMounted(resize)

function onKeydown(event: KeyboardEvent) {
  if (event.key === 'Enter' && (event.ctrlKey || event.metaKey)) {
    event.preventDefault()
    emit('submit')
  }
}

defineExpose({ focus: () => area.value?.focus() })
</script>

<template>
  <FormField
    :id="id"
    :label="label"
    :hint="hint"
    :error="error"
    :required="required"
    :count="model.length"
    :max="counter ? maxlength : undefined"
  >
    <template v-if="$slots.hint" #hint><slot name="hint" /></template>
    <template #default="{ id: controlId, describedBy, invalid }">
      <textarea
        :id="controlId"
        ref="area"
        v-model="model"
        class="control"
        :class="{ 'control--mono': mono, 'is-autosize': autosize }"
        :rows="rows"
        :placeholder="placeholder"
        :maxlength="maxlength"
        :required="required"
        :disabled="disabled"
        :aria-describedby="describedBy"
        :aria-invalid="invalid || undefined"
        @keydown="onKeydown"
      />
    </template>
  </FormField>
</template>

<style scoped>
.is-autosize {
  max-height: 70vh;
  overflow-y: auto;
  resize: none;
}
</style>
