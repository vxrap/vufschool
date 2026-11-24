<script setup lang="ts">
import { computed } from 'vue'
import type { RouteLocationRaw } from 'vue-router'
import AppIcon from './AppIcon.vue'
import AppSpinner from './AppSpinner.vue'
import type { IconName } from './icons'

type Variant = 'sun' | 'teal' | 'ghost' | 'danger' | 'danger-solid' | 'quiet'

const props = withDefaults(
  defineProps<{
    variant?: Variant
    size?: 'md' | 'sm'
    type?: 'button' | 'submit'
    icon?: IconName
    iconRight?: IconName
    loading?: boolean
    disabled?: boolean
    block?: boolean
    /** Кнопка только с иконкой: текст уходит в aria-label. */
    iconOnly?: boolean
    label?: string
    to?: RouteLocationRaw
    href?: string
    target?: string
  }>(),
  {
    variant: 'ghost',
    size: 'md',
    type: 'button',
    icon: undefined,
    iconRight: undefined,
    loading: false,
    disabled: false,
    block: false,
    iconOnly: false,
    label: undefined,
    to: undefined,
    href: undefined,
    target: undefined,
  },
)

const classes = computed(() => [
  'btn',
  `btn--${props.variant}`,
  {
    'btn--sm': props.size === 'sm',
    'btn--block': props.block,
    'btn--icon': props.iconOnly,
  },
])
</script>

<template>
  <RouterLink v-if="to" :to="to" :class="classes" :aria-label="iconOnly ? label : undefined" :title="iconOnly ? label : undefined">
    <AppIcon v-if="icon" :name="icon" />
    <span v-if="!iconOnly"><slot>{{ label }}</slot></span>
    <AppIcon v-if="iconRight" :name="iconRight" />
  </RouterLink>
  <a
    v-else-if="href"
    :href="href"
    :target="target"
    :rel="target === '_blank' ? 'noopener' : undefined"
    :class="classes"
    :aria-label="iconOnly ? label : undefined"
    :title="iconOnly ? label : undefined"
  >
    <AppIcon v-if="icon" :name="icon" />
    <span v-if="!iconOnly"><slot>{{ label }}</slot></span>
    <AppIcon v-if="iconRight" :name="iconRight" />
  </a>
  <button
    v-else
    :type="type"
    :class="classes"
    :disabled="disabled || loading"
    :aria-busy="loading || undefined"
    :aria-label="iconOnly ? label : undefined"
    :title="iconOnly ? label : undefined"
  >
    <AppSpinner v-if="loading" :size="16" />
    <AppIcon v-else-if="icon" :name="icon" />
    <span v-if="!iconOnly"><slot>{{ label }}</slot></span>
    <AppIcon v-if="iconRight && !loading" :name="iconRight" />
  </button>
</template>
