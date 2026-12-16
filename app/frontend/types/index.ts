export interface SharedProps {
  meta: Record<string, string>
  auth: {
    user: { id: number; email: string } | null
  }
  errors: Record<string, string[]>
  [key: string]: unknown
}
