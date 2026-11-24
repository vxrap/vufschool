<script setup lang="ts">
import { computed, ref } from 'vue'
import AppIcon from './AppIcon.vue'
import FormField from './FormField.vue'
import type { IconName } from './icons'

const model = defineModel<string>({ required: true })

const props = withDefaults(
  defineProps<{
    label?: string
    hint?: string
    error?: string
    required?: boolean
    id?: string
    type?: 'text' | 'email' | 'password' | 'tel' | 'url' | 'search' | 'date' | 'datetime-local'
    placeholder?: string
    maxlength?: number
    counter?: boolean
    autocomplete?: string
    inputmode?: 'text' | 'email' | 'tel' | 'url' | 'numeric' | 'decimal' | 'search'
    disabled?: boolean
    mono?: boolean
    /** Кнопка «показать/скрыть» для пароля. */
    revealable?: boolean
    icon?: IconName
    spellcheck?: boolean
    autofocus?: boolean
    /** Подпись для скринридера, если видимой подписи нет. */
    ariaLabel?: string
  }>(),
  {
    ariaLabel: undefined,
    label: undefined,
    hint: undefined,
    error: undefined,
    required: false,
    id: undefined,
    type: 'text',
    placeholder: undefined,
    maxlength: undefined,
    counter: false,
    autocomplete: undefined,
    inputmode: undefined,
    disabled: false,
    mono: false,
    revealable: false,
    icon: undefined,
    spellcheck: undefined,
    autofocus: false,
  },
)

const shown = ref(false)
const actualType = computed(() => (props.type === 'password' && shown.value ? 'text' : props.type))
const input = ref<HTMLInputElement>()

defineExpose({ focus: () => input.value?.focus() })
</script>

<template>
  <FormField
    :id="id"
    v-slot="{ id: controlId, describedBy, invalid }"
    :label="label"
    :hint="hint"
    :error="error"
    :required="required"
    :count="model.length"
    :max="counter ? maxlength : undefined"
  >
    <div class="input" :class="{ 'input--reveal': revealable, 'input--icon': icon }">
      <AppIcon v-if="icon" :name="icon" class="input__icon" :size="18" />
      <input
        :id="controlId"
        ref="input"
        v-model="model"
        class="control"
        :class="{ 'control--mono': mono }"
        :type="actualType"
        :placeholder="placeholder"
        :maxlength="maxlength"
        :autocomplete="autocomplete"
        :inputmode="inputmode"
        :required="required"
        :disabled="disabled"
        :spellcheck="spellcheck"
        :autofocus="autofocus"
        :aria-label="ariaLabel"
        :aria-describedby="describedBy"
        :aria-invalid="invalid || undefined"
      />
      <button
        v-if="revealable"
        type="button"
        class="input__reveal"
        :aria-label="shown ? 'Скрыть' : 'Показать'"
        :aria-pressed="shown"
        :title="shown ? 'Скрыть' : 'Показать'"
        @click="shown = !shown"
      >
        <AppIcon :name="shown ? 'eye-off' : 'eye'" :size="18" />
      </button>
    </div>
  </FormField>
</template>

<style scoped>
.input {
  position: relative;
}

.input--reveal .control {
  padding-right: 48px;
}

.input--icon .control {
  padding-left: 40px;
}

.input__icon {
  position: absolute;
  left: 13px;
  top: 50%;
  transform: translateY(-50%);
  color: var(--faint);
  pointer-events: none;
}

.input__reveal {
  position: absolute;
  right: 4px;
  top: 50%;
  transform: translateY(-50%);
  display: grid;
  place-items: center;
  width: 38px;
  height: 38px;
  border: 0;
  border-radius: 8px;
  background: transparent;
  color: var(--muted);
}

.input__reveal:hover {
  color: var(--teal);
  background: var(--soft);
}
</style>
