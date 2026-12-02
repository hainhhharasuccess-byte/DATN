/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      colors: {
        ink: '#0C1630',
        panel: '#15234A',
        panel2: '#121E40',
        line: '#24365F',
        line2: '#1F2F57',
        fg: '#E9EEF8',
        mute: '#9DA9C3',
        accent: { DEFAULT: '#FF8A3D', hover: '#FF9C5A', ink: '#1A1206' },
        info: '#7FB2FF',
        ok: '#5FD49A',
        okbg: '#2F9E6A',
        warn: '#F2B544',
        warnbg: '#C98A1B',
        bad: '#FF7A7A',
        badbg: '#D64545',
        fpt: { DEFAULT: '#F37021', dark: '#D35A10', light: '#FFF1E8' },
        navy: '#0B3D91',
      },
      fontFamily: {
        sans: ['"Be Vietnam Pro"', 'system-ui', 'sans-serif'],
        display: ['Lexend', '"Be Vietnam Pro"', 'system-ui', 'sans-serif'],
      },
    },
  },
  plugins: [],
}
