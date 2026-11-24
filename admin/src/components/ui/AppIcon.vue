<script setup lang="ts">
import { computed } from 'vue'
import { ICON_MAP, type IconName } from './icons'

const props = withDefaults(defineProps<{ name: IconName; size?: number; label?: string }>(), {
  size: 20,
  label: undefined,
})

const icon = computed(() => ICON_MAP[props.name])
</script>

<template>
  <svg
    class="icon"
    :width="size"
    :height="size"
    viewBox="0 0 24 24"
    focusable="false"
    :role="label ? 'img' : undefined"
    :aria-label="label"
    :aria-hidden="label ? undefined : 'true'"
  >
    <path
      v-for="(d, index) in icon.paths"
      :key="index"
      :d="d"
      :fill="icon.fill ? 'currentColor' : 'none'"
      :stroke="icon.fill ? 'none' : 'currentColor'"
      stroke-width="1.8"
      stroke-linecap="round"
      stroke-linejoin="round"
    />
  </svg>
</template>
