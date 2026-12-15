/** @type {import('tailwindcss').Config} */
module.exports = {
  darkMode: 'class',
  content: [
    './src/pages/**/*.{js,ts,jsx,tsx,mdx}',
    './src/components/**/*.{js,ts,jsx,tsx,mdx}',
    './src/app/**/*.{js,ts,jsx,tsx,mdx}',
  ],
  theme: {
    extend: {
      fontFamily: {
        sans: ['Inter', '-apple-system', 'BlinkMacSystemFont', 'SF Pro Display', 'sans-serif'],
        display: ['Plus Jakarta Sans', 'Inter', 'sans-serif'],
        mono: ['JetBrains Mono', 'monospace'],
      },
      transitionTimingFunction: {
        'spring': 'cubic-bezier(0.22, 1, 0.36, 1)',
        'spring-bounce': 'cubic-bezier(0.34, 1.56, 0.64, 1)',
      },
      colors: {
        background: 'var(--background)',
        foreground: 'var(--foreground)',
        card: {
          DEFAULT: 'var(--card)',
          foreground: 'var(--card-foreground)',
        },
        popover: {
          DEFAULT: 'var(--popover)',
          foreground: 'var(--popover-foreground)',
        },
        primary: {
          DEFAULT: 'var(--primary)',
          foreground: 'var(--primary-foreground)',
          hover: 'var(--primary-hover)',
        },
        secondary: {
          DEFAULT: 'var(--secondary)',
          foreground: 'var(--secondary-foreground)',
        },
        muted: {
          DEFAULT: 'var(--muted)',
          foreground: 'var(--muted-foreground)',
        },
        accent: {
          DEFAULT: 'var(--accent)',
          foreground: 'var(--accent-foreground)',
        },
        destructive: {
          DEFAULT: 'var(--destructive)',
          foreground: 'var(--destructive-foreground)',
        },
        success: {
          DEFAULT: 'var(--success)',
          foreground: 'var(--success-foreground)',
        },
        warning: {
          DEFAULT: 'var(--warning)',
          foreground: 'var(--warning-foreground)',
        },
        info: {
          DEFAULT: 'var(--info)',
          foreground: 'var(--info-foreground)',
        },
        border: 'var(--border)',
        input: 'var(--input)',
        ring: 'var(--ring)',
        acedex: {
          bg: 'var(--background)',
          card: 'var(--card)',
          'card-raised': 'var(--card-raised)',
          'card-hover': 'var(--secondary)',
          border: 'var(--border)',
          primary: 'var(--primary)',
          'primary-hover': 'var(--primary-hover)',
          accent: 'var(--accent)',
          'accent-soft': 'var(--accent-soft)',
          'on-accent': 'var(--primary-foreground)',
          text: 'var(--foreground)',
          'secondary-text': 'var(--muted-foreground)',
          muted: 'var(--muted-foreground)',
          success: 'var(--success)',
          warning: 'var(--warning)',
          danger: 'var(--destructive)',
          // Canonical Brand Palette (Forest Emerald & Apple Neutral System)
          emerald: '#036D3D',
          emeraldLight: '#34D399',
          accentLight: '#34D399',
          accentSoft: '#E5F0E7',
          accentSoftDark: '#162920',
          surface: '#FFFFFF',
          surfaceDark: '#252321',
          raised: '#F2F2F7',
          raisedDark: '#2E2B28',
          textDark: '#181818',
          textLight: '#F5F3EC',
          secondaryTextDark: '#868686',
          secondaryTextLight: '#8C8A89',
          line: '#E5E5EA',
          lineDark: '#33302C',
        },
      },
      backgroundImage: {
        'acedex-gradient': 'linear-gradient(135deg, var(--primary) 0%, var(--secondary) 100%)',
      },
    },
  },
  plugins: [],
};
