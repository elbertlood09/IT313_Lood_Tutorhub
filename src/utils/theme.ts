import { Platform, type ViewStyle } from 'react-native';

export const colors = {
  navy: '#376B45',
  navyDeep: '#254A30',
  navySoft: '#78A97B',
  primary: '#6FA873',
  accent: '#E5F2E4',
  background: '#F4F8F2',
  surface: '#FFFFFF',
  border: '#DCE8D9',
  text: '#1D2B20',
  textMuted: '#667568',
  textOnNavy: '#FFFFFF',
  textOnNavyMuted: '#D6E8D6',
  success: '#0F766E',
  successSoft: '#D8F1E9',
  danger: '#B91C1C',
  field: '#FBFDF9',
} as const;

export const spacing = {
  xs: 4,
  sm: 8,
  md: 12,
  lg: 16,
  xl: 24,
  xxl: 32,
} as const;

export const radius = {
  sm: 8,
  md: 12,
  lg: 16,
  xl: 24,
  pill: 999,
} as const;

export const typography = {
  title: 24,
  heading: 18,
  body: 15,
  small: 13,
  tiny: 11,
} as const;

/** Platform specific card shadow. */
export const cardShadow: ViewStyle =
  Platform.select<ViewStyle>({
    ios: {
      shadowColor: colors.navyDeep,
      shadowOpacity: 0.08,
      shadowRadius: 12,
      shadowOffset: { width: 0, height: 6 },
    },
    android: { elevation: 3 },
    default: {},
  }) ?? {};

/** Platform specific shadow for pressed / floating elements. */
export const raisedShadow: ViewStyle =
  Platform.select<ViewStyle>({
    ios: {
      shadowColor: colors.navyDeep,
      shadowOpacity: 0.16,
      shadowRadius: 16,
      shadowOffset: { width: 0, height: 8 },
    },
    android: { elevation: 6 },
    default: {},
  }) ?? {};
