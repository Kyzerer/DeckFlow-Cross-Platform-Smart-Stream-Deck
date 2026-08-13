---
name: Midnight Glass
colors:
  surface: '#131313'
  surface-dim: '#131313'
  surface-bright: '#393939'
  surface-container-lowest: '#0e0e0e'
  surface-container-low: '#1b1b1b'
  surface-container: '#1f1f1f'
  surface-container-high: '#2a2a2a'
  surface-container-highest: '#353535'
  on-surface: '#e2e2e2'
  on-surface-variant: '#c1c6d7'
  inverse-surface: '#e2e2e2'
  inverse-on-surface: '#303030'
  outline: '#8b90a0'
  outline-variant: '#414755'
  surface-tint: '#adc6ff'
  primary: '#adc6ff'
  on-primary: '#002e69'
  primary-container: '#4b8eff'
  on-primary-container: '#00285c'
  inverse-primary: '#005bc1'
  secondary: '#adc6ff'
  on-secondary: '#082f65'
  secondary-container: '#26467d'
  on-secondary-container: '#98b5f3'
  tertiary: '#ffb595'
  on-tertiary: '#571e00'
  tertiary-container: '#ef6719'
  on-tertiary-container: '#4c1a00'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#d8e2ff'
  primary-fixed-dim: '#adc6ff'
  on-primary-fixed: '#001a41'
  on-primary-fixed-variant: '#004493'
  secondary-fixed: '#d8e2ff'
  secondary-fixed-dim: '#adc6ff'
  on-secondary-fixed: '#001a41'
  on-secondary-fixed-variant: '#26467d'
  tertiary-fixed: '#ffdbcc'
  tertiary-fixed-dim: '#ffb595'
  on-tertiary-fixed: '#351000'
  on-tertiary-fixed-variant: '#7c2e00'
  background: '#131313'
  on-background: '#e2e2e2'
  surface-variant: '#353535'
typography:
  display:
    fontFamily: Inter
    fontSize: 48px
    fontWeight: '700'
    lineHeight: 56px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Inter
    fontSize: 32px
    fontWeight: '600'
    lineHeight: 40px
    letterSpacing: -0.02em
  headline-lg-mobile:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
    letterSpacing: -0.01em
  headline-md:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '600'
    lineHeight: 32px
    letterSpacing: -0.01em
  body-lg:
    fontFamily: Inter
    fontSize: 18px
    fontWeight: '400'
    lineHeight: 28px
    letterSpacing: -0.01em
  body-md:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
    letterSpacing: '0'
  label-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '500'
    lineHeight: 20px
    letterSpacing: 0.01em
  label-sm:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '600'
    lineHeight: 16px
    letterSpacing: 0.02em
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  unit: 4px
  gutter: 24px
  margin-mobile: 16px
  margin-desktop: 48px
  container-max: 1200px
---

## Brand & Style

The design system embodies a premium, immersive aesthetic inspired by spatial computing and high-end automotive interfaces. It prioritizes depth through light refraction rather than physical shadows. The target audience is sophisticated users who value focus, clarity, and a "lights-out" environment that reduces eye strain while maintaining a high-energy pulse through vibrant accents.

The style is a synthesis of **Glassmorphism** and **Minimalism**. It utilizes pure black voids to create infinite depth, contrasted by floating translucent "glass" planes that organize content. The emotional response is one of precision, luxury, and futuristic utility.

## Colors

The palette is strictly controlled to maintain the "Midnight" atmosphere. 

- **The Void:** Use pure black (#000000) as the base canvas level. This ensures maximum contrast and deep blacks on OLED displays.
- **The Glass:** Backgrounds for containers use a semi-transparent white tint with a heavy backdrop blur (minimum 20px).
- **The Pulse:** Use Electric Blue (#007AFF) exclusively for primary calls to action, active states, and critical progress indicators.
- **The Edge:** Borders must be ultra-thin (1px) using low-opacity white to simulate the catch-light on a glass edge.

## Typography

This design system uses **Inter** to achieve a systematic, neutral, and highly legible look that mimics SF Pro. 

- **Tracking:** Apply tight letter spacing (-1% to -2%) for headlines to create a compact, modern feel.
- **Contrast:** Use pure white (#FFFFFF) for primary headings and a muted grey (#A1A1A6) for secondary body text to establish a clear information hierarchy.
- **Scale:** Maintain a generous type scale to ensure readability against blurred glass backgrounds.

## Layout & Spacing

The layout philosophy follows a **Fluid Grid** with generous inner-container padding. 

- **Grid:** A 12-column system is used for desktop, 8-column for tablet, and 4-column for mobile.
- **Spacing Rhythm:** Based on a 4px baseline. Most components should use 12px (3 units) or 24px (6 units) for padding to match the corner radii.
- **Safe Areas:** Cards and glass containers should have a minimum of 24px internal padding to prevent content from crowding the rounded edges.

## Elevation & Depth

Depth is communicated through **Z-axis stacking** and **Refraction** rather than shadows.

- **Level 0 (Base):** Pure Black (#000000).
- **Level 1 (Surface):** Glass containers with `backdrop-filter: blur(20px)` and a subtle 1px border.
- **Level 2 (Hover/Active):** Increase background opacity slightly or add a subtle inner glow (1px white stroke at 20% opacity).
- **Floating Elements:** Modals and tooltips should have a slightly higher opacity glass and a more pronounced white border to appear "closer" to the user.

## Shapes

The shape language is defined by **large, concentric radii**. 

- **Cards/Containers:** Use 24px for all primary container corners.
- **Inner Elements:** Buttons, inputs, and chips nested inside cards should use 12px radii to maintain visual harmony.
- **Consistency:** Never use sharp corners. Even small icons or decorative elements should have a slight (2px-4px) rounding to soften the aesthetic.

## Components

- **Buttons:**
  - **Primary:** Solid Electric Blue (#007AFF) with white text. High-gloss finish (subtle top-to-bottom gradient).
  - **Secondary:** Glass background with 1px white border (15% opacity).
- **Cards:** Heavy backdrop blur, 24px radius, and a 1px border. Do not use background colors other than the semi-transparent white glass tint.
- **Input Fields:** Darker glass (more transparent) with a 1px border. On focus, the border transitions to Electric Blue.
- **Chips/Badges:** Pill-shaped (fully rounded) with a low-opacity Electric Blue background for active states or glass for neutral states.
- **Lists:** Separated by thin 1px lines (10% white opacity) that do not reach the full width of the container.
- **Glass Overlays:** For navigation bars and footers, use a fixed position with a blur of 30px to allow content to scroll beautifully underneath.