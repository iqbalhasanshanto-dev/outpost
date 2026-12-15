import React from "react";

interface IconProps {
  className?: string;
}

const baseProps = {
  fill: "none",
  stroke: "currentColor",
  strokeWidth: 1.75,
  strokeLinecap: "round" as const,
  strokeLinejoin: "round" as const,
  "aria-hidden": true,
};

export function IconUser({ className = "h-5 w-5" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <circle cx="12" cy="8" r="4" />
      <path d="M4 20c1.5-4 5-6 8-6s6.5 2 8 6" />
    </svg>
  );
}

export function IconChild({ className = "h-5 w-5" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <circle cx="12" cy="12" r="8" />
      <path d="M9.5 10.5h.01M14.5 10.5h.01" />
      <path d="M9.5 14.5c.8.9 1.6 1.3 2.5 1.3s1.7-.4 2.5-1.3" />
      <path d="M12 4c0-1.2.8-2 2-2" />
    </svg>
  );
}

export function IconMaternal({ className = "h-5 w-5" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <circle cx="12" cy="5.5" r="2.5" />
      <path d="M10 10.5c0-1.1.9-2 2-2s2 .9 2 2v1.2c1.8.8 3 2.5 3 4.5 0 2.1-1.5 3.8-3.5 4.2V22h-3v-1.8c-1.5-.4-2.5-1.7-2.5-3.4v-3.3c0-1.7.9-3 2-3z" />
    </svg>
  );
}

export function IconMic({ className = "h-4 w-4" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <rect x="9" y="3" width="6" height="11" rx="3" />
      <path d="M5 11a7 7 0 0 0 14 0" />
      <path d="M12 18v3M8.5 21h7" />
    </svg>
  );
}

export function IconStop({ className = "h-4 w-4" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <rect x="6" y="6" width="12" height="12" rx="2" fill="currentColor" />
    </svg>
  );
}

export function IconShield({ className = "h-4 w-4" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <path d="M12 3l7 3v5c0 4.8-3 8.5-7 10-4-1.5-7-5.2-7-10V6l7-3z" />
      <path d="M9.5 12l1.8 1.8 3.5-3.8" />
    </svg>
  );
}

export function IconLock({ className = "h-3.5 w-3.5" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <rect x="5" y="11" width="14" height="10" rx="2" />
      <path d="M8 11V7a4 4 0 0 1 8 0v4" />
    </svg>
  );
}

export function IconPhone({ className = "h-4 w-4" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 0 0 1-6-6 19.8 19.8 0 0 1-3.1-8.7A2 2 0 0 1 4.1 2h3a2 2 0 0 1 2 1.7c.1 1 .4 2 .7 2.9a2 2 0 0 1-.5 2.1L8 10a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.5c.9.3 1.9.6 2.9.7a2 2 0 0 1 1.7 2z" />
    </svg>
  );
}

export function IconHospital({ className = "h-4 w-4" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <path d="M4 21V5a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v16" />
      <path d="M2 21h20M9 21v-5h6v5M12 7v5M9.5 9.5h5" />
    </svg>
  );
}

export function IconPin({ className = "h-4 w-4" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <path d="M12 21s7-5.7 7-11a7 7 0 1 0-14 0c0 5.3 7 11 7 11z" />
      <circle cx="12" cy="10" r="2.5" />
    </svg>
  );
}

export function IconSync({ className = "h-4 w-4" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <path d="M21 12a9 9 0 0 0-15.4-6.4L3 8" />
      <path d="M3 3v5h5" />
      <path d="M3 12a9 9 0 0 0 15.4 6.4L21 16" />
      <path d="M16 16h5v5" />
    </svg>
  );
}

export function IconCheck({ className = "h-3.5 w-3.5" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <path d="M5 12.5l4.5 4.5L19 7.5" />
    </svg>
  );
}

export function IconChevronDown({ className = "h-4 w-4" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <path d="M6 9l6 6 6-6" />
    </svg>
  );
}

export function IconChevronLeft({ className = "h-4 w-4" }: IconProps) {
  return (
    <svg viewBox="0 0 24 24" className={className} {...baseProps}>
      <path d="M15 18l-6-6 6-6" />
    </svg>
  );
}

export function SymptomIcon({
  id,
  className = "h-4 w-4 shrink-0",
}: {
  id: string;
  className?: string;
}) {
  switch (id) {
    case "fever":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <path d="M14 14.8V5a2 2 0 1 0-4 0v9.8a4 4 0 1 0 4 0z" />
          <circle cx="12" cy="17.5" r="1.2" fill="currentColor" />
        </svg>
      );
    case "breathing":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <path d="M9.6 4.6A2 2 0 1 1 11 8H2" />
          <path d="M17.6 8.6A2 2 0 1 1 19 12H2" />
          <path d="M12.6 19.4A2 2 0 1 0 14 16H2" />
        </svg>
      );
    case "chest_pain":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <path d="M2 12h4l2.5-6 4 12 2.5-6H22" />
        </svg>
      );
    case "bleeding":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <path d="M12 3.5C8.5 8.5 6 11.7 6 15a6 6 0 1 0 12 0c0-3.3-2.5-6.5-6-11.5z" />
        </svg>
      );
    case "stomach":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <circle cx="12" cy="12" r="9" />
          <path d="M8.5 12h7M12 8.5v7" />
        </svg>
      );
    case "headache":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <circle cx="12" cy="12" r="8" />
          <path d="M12 8v4l2.5 2.5" />
        </svg>
      );
    case "diarrhea":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <path d="M4 10c2-2 4-2 6 0s4 2 6 0 4-2 4 0" />
          <path d="M4 15c2-2 4-2 6 0s4 2 6 0 4-2 4 0" />
        </svg>
      );
    case "pregnancy":
      return <IconMaternal className={className} />;
    case "injury":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <path d="M18.4 5.6a4 4 0 0 0-5.7 0L5.6 12.7a4 4 0 1 0 5.7 5.7l7.1-7.1a4 4 0 0 0 0-5.7z" />
          <path d="M10 10l4 4" />
        </svg>
      );
    case "dizziness":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <path d="M12 3a9 9 0 1 0 9 9" />
          <path d="M12 7a5 5 0 1 0 5 5" />
          <circle cx="12" cy="12" r="1.2" fill="currentColor" />
        </svg>
      );
    case "rash":
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <circle cx="8" cy="9" r="1.5" />
          <circle cx="15" cy="8" r="1.5" />
          <circle cx="11" cy="15" r="1.5" />
          <circle cx="17" cy="14" r="1.5" />
          <circle cx="6.5" cy="15" r="1" />
        </svg>
      );
    default:
      return (
        <svg viewBox="0 0 24 24" className={className} {...baseProps}>
          <circle cx="6" cy="12" r="1.5" fill="currentColor" />
          <circle cx="12" cy="12" r="1.5" fill="currentColor" />
          <circle cx="18" cy="12" r="1.5" fill="currentColor" />
        </svg>
      );
  }
}
