import { useEffect, useState } from 'react'

const API = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4000'

interface Property {
  id: string
  address: string
  city: string
  zip: string
  property_type: string
  bedrooms: number
  bathrooms: string
  square_footage: string
  year_built: number
  condition_score: string
  condition_label: string
  zillow_estimate: string
  redfin_estimate: string | null
  appraisal_value: string | null
  bpo_value: string | null
  avm_value: string
  avm_floor: string
  avm_ceiling: string
  rf_confidence: string
  needs_review: boolean
  anomaly_count: number
  sources: string[]
}

interface KPIs {
  total_listings: string
  needs_review_count: string
  total_anomalies: string
  avg_condition_score: string
  last_scrape_time: string
}

interface Anomaly {
  address: string
  city: string
  flag_type: string
  severity: string
  description: string
  pct_difference: string | null
}

function fmt(v: string | null | undefined) {
  if (!v) return 'N/A'
  return '$' + Number(v).toLocaleString()
}

function ConditionBadge({ score, label }: { score: string; label: string }) {
  const s = parseFloat(score)
  const color = s >= 7 ? '#1D9E75' : s >= 5 ? '#BA7517' : '#E24B4A'
  const bg   = s >= 7 ? '#E1F5EE' : s >= 5 ? '#FAEEDA' : '#FCEBEB'
  return (
    <span style={{ background: bg, color, border: `1px solid ${color}`, borderRadius: 6, padding: '2px 8px', fontSize: 11, fontWeight: 500 }}>
      {score}/10 {label}
    </span>
  )
}

function StatusBadge({ needs_review }: { needs_review: boolean }) {
  return needs_review
    ? <span style={{ background: '#FCEBEB', color: '#A32D2D', border: '1px solid #E24B4A', borderRadius: 6, padding: '2px 8px', fontSize: 11, fontWeight: 500 }}>⚠ REVIEW</span>
    : <span style={{ background: '#E1F5EE', color: '#085041', border: '1px solid #1D9E75', borderRadius: 6, padding: '2px 8px', fontSize: 11, fontWeight: 500 }}>✓ CLEAR</span>
}

export default function Dashboard() {
  const [data, setData]       = useState<{ listings: Property[]; kpis: KPIs; queue: Anomaly[] } | null>(null)
  const [loading, setLoading] = useState(true)
  const [selected, setSelected] = useState<Property | null>(null)
  const [chatMsg, setChatMsg] = useState('')
  const [chatHistory, setChatHistory] = useState<{ role: string; text: string }[]>([
    { role: 'bot', text: 'Hi! Ask me about any property, anomaly, or valuation. Try: "Tell me about Roberts Road"' }
  ])
  const [chatLoading, setChatLoading] = useState(false)
  const [tab, setTab] = useState<'listings' | 'queue' | 'chat'>('listings')

  useEffect(() => {
    fetch(`${API}/api/properties`)
      .then(r => r.json())
      .then(d => { setData(d); setLoading(false) })
      .catch(() => setLoading(false))
  }, [])

  async function sendChat() {
    if (!chatMsg.trim() || chatLoading) return
    const msg = chatMsg.trim()
    setChatMsg('')
    setChatHistory(h => [...h, { role: 'user', text: msg }])
    setChatLoading(true)
    try {
      const res = await fetch(`${API}/api/chat`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ message: msg, session_id: 'dashboard' })
      })
      const d = await res.json()
      setChatHistory(h => [...h, { role: 'bot', text: d.reply || 'No response' }])
    } catch {
      setChatHistory(h => [...h, { role: 'bot', text: 'Error connecting to chatbot.' }])
    }
    setChatLoading(false)
  }

  if (loading) return (
    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', height: '100vh', fontFamily: 'sans-serif', color: '#666' }}>
      Loading Patriot Protocol...
    </div>
  )

  if (!data) return (
    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', height: '100vh', fontFamily: 'sans-serif', color: '#E24B4A' }}>
      Cannot connect to API at {API}
    </div>
  )

  const { listings, kpis, queue } = data

  return (
    <div style={{ fontFamily: 'system-ui, sans-serif', background: '#f8f8f6', minHeight: '100vh', color: '#1a1a1a' }}>

      {/* Header */}
      <div style={{ background: '#1a1a2e', color: 'white', padding: '14px 24px', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <div>
          <div style={{ fontWeight: 700, fontSize: 18, letterSpacing: 1 }}>PATRIOT PROTOCOL</div>
          <div style={{ fontSize: 11, color: '#9999bb', marginTop: 2 }}>Fannie Mae Property Designation Assistant · George Mason University</div>
        </div>
        <div style={{ fontSize: 11, color: '#9999bb' }}>
          Last scrape: {kpis.last_scrape_time ? new Date(kpis.last_scrape_time).toLocaleString() : 'N/A'}
        </div>
      </div>

      {/* KPI Cards */}
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 12, padding: '16px 24px' }}>
        {[
          { label: 'Total Listings',    value: kpis.total_listings,      color: '#185FA5', bg: '#E6F1FB' },
          { label: 'Needs Review',      value: kpis.needs_review_count,  color: '#A32D2D', bg: '#FCEBEB' },
          { label: 'Total Anomalies',   value: kpis.total_anomalies,     color: '#854F0B', bg: '#FAEEDA' },
          { label: 'Avg Condition',     value: kpis.avg_condition_score ? Number(kpis.avg_condition_score).toFixed(1) + '/10' : 'N/A', color: '#085041', bg: '#E1F5EE' },
        ].map(k => (
          <div key={k.label} style={{ background: k.bg, border: `1px solid ${k.color}33`, borderRadius: 10, padding: '14px 16px' }}>
            <div style={{ fontSize: 11, color: k.color, fontWeight: 500, marginBottom: 4 }}>{k.label}</div>
            <div style={{ fontSize: 28, fontWeight: 700, color: k.color }}>{k.value}</div>
          </div>
        ))}
      </div>

      {/* Tabs */}
      <div style={{ display: 'flex', gap: 4, padding: '0 24px', marginBottom: 12 }}>
        {(['listings', 'queue', 'chat'] as const).map(t => (
          <button key={t} onClick={() => setTab(t)} style={{
            padding: '7px 18px', borderRadius: 20, border: 'none', cursor: 'pointer', fontSize: 12, fontWeight: 500,
            background: tab === t ? '#1a1a2e' : '#e0e0d8', color: tab === t ? 'white' : '#555'
          }}>
            {t === 'listings' ? `Listings (${listings.length})` : t === 'queue' ? `Review Queue (${queue.length})` : 'Chatbot'}
          </button>
        ))}
      </div>

      <div style={{ padding: '0 24px 24px', display: 'grid', gridTemplateColumns: selected ? '1fr 380px' : '1fr', gap: 16 }}>

        {/* Main content */}
        <div>

          {/* Listings Tab */}
          {tab === 'listings' && (
            <div style={{ background: 'white', borderRadius: 10, border: '1px solid #e0e0d8', overflow: 'hidden' }}>
              <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: 13 }}>
                <thead>
                  <tr style={{ background: '#f4f4f0', borderBottom: '1px solid #e0e0d8' }}>
                    {['Address', 'Type', 'Condition', 'Zillow', 'Appraisal', 'AVM (Floor–Ceiling)', 'BPO', 'Conf', 'Status'].map(h => (
                      <th key={h} style={{ padding: '10px 12px', textAlign: 'left', fontWeight: 600, fontSize: 11, color: '#555', whiteSpace: 'nowrap' }}>{h}</th>
                    ))}
                  </tr>
                </thead>
                <tbody>
                  {listings.map((p, i) => (
                    <tr key={p.id} onClick={() => setSelected(selected?.id === p.id ? null : p)}
                      style={{ borderBottom: '1px solid #f0f0ec', cursor: 'pointer',
                        background: selected?.id === p.id ? '#EEF6FF' : p.needs_review ? '#fff9f9' : i % 2 === 0 ? 'white' : '#fafaf8'
                      }}>
                      <td style={{ padding: '10px 12px', fontWeight: 500 }}>
                        <div>{p.address}</div>
                        <div style={{ fontSize: 11, color: '#888' }}>{p.city}, VA {p.zip}</div>
                      </td>
                      <td style={{ padding: '10px 12px', color: '#555' }}>{p.property_type}</td>
                      <td style={{ padding: '10px 12px' }}><ConditionBadge score={p.condition_score} label={p.condition_label} /></td>
                      <td style={{ padding: '10px 12px' }}>{fmt(p.zillow_estimate)}</td>
                      <td style={{ padding: '10px 12px' }}>{fmt(p.appraisal_value)}</td>
                      <td style={{ padding: '10px 12px' }}>
                        <div style={{ fontWeight: 600 }}>{fmt(p.avm_value)}</div>
                        <div style={{ fontSize: 11, color: '#888' }}>{fmt(p.avm_floor)} – {fmt(p.avm_ceiling)}</div>
                      </td>
                      <td style={{ padding: '10px 12px' }}>{fmt(p.bpo_value)}</td>
                      <td style={{ padding: '10px 12px', color: '#555' }}>{p.rf_confidence ? (Number(p.rf_confidence) * 100).toFixed(0) + '%' : 'N/A'}</td>
                      <td style={{ padding: '10px 12px' }}><StatusBadge needs_review={p.needs_review} /></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}

          {/* Review Queue Tab */}
          {tab === 'queue' && (
            <div style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
              {queue.length === 0 && <div style={{ background: 'white', borderRadius: 10, padding: 24, color: '#888', textAlign: 'center' }}>No items in review queue</div>}
              {queue.map((a, i) => (
                <div key={i} style={{ background: 'white', borderRadius: 10, border: `1px solid ${a.severity === 'HIGH' ? '#E24B4A' : '#BA7517'}`, padding: '14px 16px' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: 6 }}>
                    <div>
                      <span style={{ fontWeight: 600, fontSize: 14 }}>{a.address}</span>
                      <span style={{ color: '#888', fontSize: 12, marginLeft: 8 }}>{a.city}, VA</span>
                    </div>
                    <span style={{
                      background: a.severity === 'HIGH' ? '#FCEBEB' : '#FAEEDA',
                      color: a.severity === 'HIGH' ? '#A32D2D' : '#854F0B',
                      border: `1px solid ${a.severity === 'HIGH' ? '#E24B4A' : '#BA7517'}`,
                      borderRadius: 6, padding: '2px 8px', fontSize: 11, fontWeight: 700
                    }}>{a.severity}</span>
                  </div>
                  <div style={{ fontSize: 12, fontWeight: 500, color: '#444', marginBottom: 4 }}>{a.flag_type.replace('_', ' ')}</div>
                  <div style={{ fontSize: 12, color: '#666' }}>{a.description}</div>
                  {a.pct_difference && (
                    <div style={{ marginTop: 6, fontSize: 12, color: '#A32D2D', fontWeight: 600 }}>
                      {a.pct_difference}% divergence
                    </div>
                  )}
                </div>
              ))}
            </div>
          )}

          {/* Chat Tab */}
          {tab === 'chat' && (
            <div style={{ background: 'white', borderRadius: 10, border: '1px solid #e0e0d8', display: 'flex', flexDirection: 'column', height: 480 }}>
              <div style={{ padding: '12px 16px', borderBottom: '1px solid #e0e0d8', fontWeight: 600, fontSize: 13 }}>
                Property Intelligence Chatbot
              </div>
              <div style={{ flex: 1, overflowY: 'auto', padding: 16, display: 'flex', flexDirection: 'column', gap: 10 }}>
                {chatHistory.map((m, i) => (
                  <div key={i} style={{ display: 'flex', justifyContent: m.role === 'user' ? 'flex-end' : 'flex-start' }}>
                    <div style={{
                      maxWidth: '80%', padding: '8px 12px', borderRadius: 10, fontSize: 13, lineHeight: 1.6,
                      background: m.role === 'user' ? '#1a1a2e' : '#f4f4f0',
                      color: m.role === 'user' ? 'white' : '#1a1a1a'
                    }}>
                      {m.text}
                    </div>
                  </div>
                ))}
                {chatLoading && (
                  <div style={{ display: 'flex', justifyContent: 'flex-start' }}>
                    <div style={{ background: '#f4f4f0', padding: '8px 12px', borderRadius: 10, fontSize: 13, color: '#888' }}>Thinking...</div>
                  </div>
                )}
              </div>
              <div style={{ padding: 12, borderTop: '1px solid #e0e0d8', display: 'flex', gap: 8 }}>
                <input
                  value={chatMsg}
                  onChange={e => setChatMsg(e.target.value)}
                  onKeyDown={e => e.key === 'Enter' && sendChat()}
                  placeholder='Ask about a property, anomaly, or market...'
                  style={{ flex: 1, padding: '8px 12px', borderRadius: 8, border: '1px solid #ccc', fontSize: 13, outline: 'none' }}
                />
                <button onClick={sendChat} disabled={chatLoading}
                  style={{ padding: '8px 16px', background: '#1a1a2e', color: 'white', border: 'none', borderRadius: 8, cursor: 'pointer', fontSize: 13, fontWeight: 500 }}>
                  Send
                </button>
              </div>
            </div>
          )}
        </div>

        {/* Property Detail Panel */}
        {selected && (
          <div style={{ background: 'white', borderRadius: 10, border: '1px solid #e0e0d8', padding: 16, alignSelf: 'start', position: 'sticky', top: 16 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 12 }}>
              <div style={{ fontWeight: 700, fontSize: 14 }}>{selected.address}</div>
              <button onClick={() => setSelected(null)} style={{ background: 'none', border: 'none', cursor: 'pointer', fontSize: 16, color: '#888' }}>✕</button>
            </div>
            <div style={{ fontSize: 12, color: '#888', marginBottom: 12 }}>{selected.city}, VA {selected.zip} · {selected.property_type}</div>

            <div style={{ marginBottom: 12 }}>
              <StatusBadge needs_review={selected.needs_review} />
              <span style={{ marginLeft: 8 }}><ConditionBadge score={selected.condition_score} label={selected.condition_label} /></span>
            </div>

            <div style={{ fontSize: 12, fontWeight: 600, color: '#555', marginBottom: 6, textTransform: 'uppercase', letterSpacing: 0.5 }}>Property Details</div>
            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 4, fontSize: 12, marginBottom: 12 }}>
              {[
                ['Beds', selected.bedrooms],
                ['Baths', selected.bathrooms],
                ['Sqft', Number(selected.square_footage).toLocaleString()],
                ['Built', selected.year_built],
              ].map(([k, v]) => (
                <div key={String(k)} style={{ background: '#f8f8f6', borderRadius: 6, padding: '6px 8px' }}>
                  <div style={{ color: '#888', fontSize: 10 }}>{k}</div>
                  <div style={{ fontWeight: 600 }}>{v}</div>
                </div>
              ))}
            </div>

            <div style={{ fontSize: 12, fontWeight: 600, color: '#555', marginBottom: 6, textTransform: 'uppercase', letterSpacing: 0.5 }}>Valuations</div>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 4, fontSize: 12, marginBottom: 12 }}>
              {[
                ['Zillow',    selected.zillow_estimate],
                ['Redfin',    selected.redfin_estimate],
                ['Appraisal', selected.appraisal_value],
                ['BPO',       selected.bpo_value],
              ].map(([k, v]) => (
                <div key={String(k)} style={{ display: 'flex', justifyContent: 'space-between', padding: '5px 8px', background: '#f8f8f6', borderRadius: 6 }}>
                  <span style={{ color: '#666' }}>{k}</span>
                  <span style={{ fontWeight: 600 }}>{fmt(v as string)}</span>
                </div>
              ))}
              <div style={{ padding: '8px', background: '#E6F1FB', borderRadius: 6, border: '1px solid #378ADD' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 3 }}>
                  <span style={{ color: '#185FA5', fontWeight: 600 }}>RF AVM</span>
                  <span style={{ fontWeight: 700, color: '#185FA5' }}>{fmt(selected.avm_value)}</span>
                </div>
                <div style={{ fontSize: 11, color: '#378ADD' }}>
                  Floor {fmt(selected.avm_floor)} · Ceiling {fmt(selected.avm_ceiling)}
                </div>
                <div style={{ fontSize: 11, color: '#378ADD', marginTop: 2 }}>
                  Confidence: {(Number(selected.rf_confidence) * 100).toFixed(0)}%
                </div>
              </div>
            </div>

            <div style={{ fontSize: 12, fontWeight: 600, color: '#555', marginBottom: 6, textTransform: 'uppercase', letterSpacing: 0.5 }}>Sources</div>
            <div style={{ display: 'flex', flexWrap: 'wrap', gap: 4 }}>
              {selected.sources.map(s => (
                <span key={s} style={{ background: '#EEEDFE', color: '#3C3489', borderRadius: 6, padding: '2px 8px', fontSize: 11, fontWeight: 500 }}>{s}</span>
              ))}
            </div>
          </div>
        )}
      </div>
    </div>
  )
}
