import { useState } from 'react'

interface LabWork {
  id: number
  title: string
  description: string
  folder: string
  technologies: string[]
  files: string[]
}

const labWorks: LabWork[] = [
  {
    id: 1,
    title: 'Резервное копирование с отправкой на FTP',
    description: 'Shell-скрипт бэкапа каталога с автоматическим поиском FTP-сервера в заданной сети и запуском по расписанию через cron/systemd.',
    folder: 'lab1-backup/',
    technologies: ['Bash', 'systemd timer', 'cron', 'FTP', 'nc', 'tar', 'curl'],
    files: [
      'ftp_backup.sh — основной скрипт резервного копирования',
      'ftp-backup.service — юнит systemd (oneshot)',
      'ftp-backup.timer — таймер systemd (каждые 10 мин)',
      'README.md — отчёт о выполнении',
    ],
  },
  {
    id: 2,
    title: 'Мониторинг процессов: ps против eBPF',
    description: 'Экспериментальное доказательство того, что polling-утилиты (ps) теряют короткоживущие процессы. Сравнение с bpftrace (eBPF).',
    folder: 'lab2-ps-ebpf/',
    technologies: ['Bash', 'ps', 'bpftrace', 'eBPF', 'tracepoints'],
    files: [
      'snapshot_monitor.sh — polling-мониторинг через ps',
      'process_storm.sh — генератор короткоживущих процессов',
      'compare_idle.sh — сравнение ps/bpftrace без нагрузки',
      'compare_loaded.sh — сравнение ps/bpftrace с нагрузкой',
      'README.md — отчёт с результатами эксперимента',
    ],
  },
  {
    id: 3,
    title: 'Конвейер мониторинга: eBPF → Prometheus → Grafana',
    description: 'Полный pipeline: BCC-экспортёр с 6 счётчиками ядра отдаёт метрики через prometheus_client. Prometheus и Grafana в Docker, дашборд из 8 панелей.',
    folder: 'lab3-ebpf-monitoring/',
    technologies: ['Python', 'BCC/eBPF', 'prometheus_client', 'Docker', 'Prometheus', 'Grafana', 'PromQL'],
    files: [
      'exporter/kernel_exporter.py — eBPF-экспортёр (BCC + prometheus_client)',
      'docker-compose.yml — Prometheus + Grafana',
      'config/prometheus.yml — конфигурация скрапинга',
      'config/grafana/ — provisioning datasource и дашборда',
      'scripts/start_exporter.sh — запуск экспортёра с проверками',
      'scripts/loadgen.sh — генератор нагрузки',
      'README.md — полный отчёт с архитектурой',
    ],
  },
]

function App() {
  const [selectedLab, setSelectedLab] = useState<number | null>(null)

  return (
    <div className="min-h-screen bg-gray-900 text-gray-100">
      {/* Header */}
      <header className="bg-gray-800 border-b border-gray-700 shadow-lg">
        <div className="max-w-6xl mx-auto px-6 py-6">
          <h1 className="text-3xl font-bold text-white">
            📋 Администрирование серверов
          </h1>
          <p className="text-gray-400 mt-2">
            Лабораторные работы — Петров Иван Сергеевич, ИКС-23-2Б
          </p>
        </div>
      </header>

      {/* Main content */}
      <main className="max-w-6xl mx-auto px-6 py-8">
        {/* Lab cards */}
        <div className="grid gap-6 md:grid-cols-3 mb-8">
          {labWorks.map((lab) => (
            <button
              key={lab.id}
              onClick={() => setSelectedLab(selectedLab === lab.id ? null : lab.id)}
              className={`text-left p-6 rounded-xl border transition-all duration-200 ${
                selectedLab === lab.id
                  ? 'bg-blue-900/30 border-blue-500 shadow-lg shadow-blue-500/10'
                  : 'bg-gray-800 border-gray-700 hover:border-gray-500 hover:bg-gray-750'
              }`}
            >
              <div className="flex items-center gap-3 mb-3">
                <span className="text-2xl">
                  {lab.id === 1 ? '💾' : lab.id === 2 ? '🔍' : '📊'}
                </span>
                <span className="text-sm font-medium text-blue-400">
                  ЛР №{lab.id}
                </span>
              </div>
              <h2 className="text-lg font-semibold text-white mb-2">
                {lab.title}
              </h2>
              <p className="text-sm text-gray-400 leading-relaxed">
                {lab.description}
              </p>
            </button>
          ))}
        </div>

        {/* Detail panel */}
        {selectedLab !== null && (
          <div className="bg-gray-800 rounded-xl border border-gray-700 p-6 animate-fadeIn">
            {(() => {
              const lab = labWorks.find((l) => l.id === selectedLab)!
              return (
                <>
                  <h3 className="text-xl font-bold text-white mb-4">
                    {lab.id === 1 ? '💾' : lab.id === 2 ? '🔍' : '📊'}{' '}
                    Лабораторная работа №{lab.id}: {lab.title}
                  </h3>

                  <div className="grid md:grid-cols-2 gap-6">
                    {/* Technologies */}
                    <div>
                      <h4 className="text-sm font-semibold text-gray-400 uppercase tracking-wide mb-3">
                        Технологии
                      </h4>
                      <div className="flex flex-wrap gap-2">
                        {lab.technologies.map((tech) => (
                          <span
                            key={tech}
                            className="px-3 py-1 bg-gray-700 text-gray-300 rounded-full text-sm"
                          >
                            {tech}
                          </span>
                        ))}
                      </div>
                    </div>

                    {/* Files */}
                    <div>
                      <h4 className="text-sm font-semibold text-gray-400 uppercase tracking-wide mb-3">
                        Файлы ({lab.folder})
                      </h4>
                      <ul className="space-y-1">
                        {lab.files.map((file) => (
                          <li key={file} className="text-sm text-gray-300 flex items-start gap-2">
                            <span className="text-blue-400 mt-0.5">📄</span>
                            <span>{file}</span>
                          </li>
                        ))}
                      </ul>
                    </div>
                  </div>

                  {/* Key features */}
                  <div className="mt-6 pt-4 border-t border-gray-700">
                    <h4 className="text-sm font-semibold text-gray-400 uppercase tracking-wide mb-3">
                      Ключевые особенности
                    </h4>
                    <div className="text-sm text-gray-300 space-y-2">
                      {lab.id === 1 && (
                        <>
                          <p>• Валидация IP-адресов и масок подсети (проверка непрерывности маски)</p>
                          <p>• Поиск FTP через <code className="bg-gray-700 px-1 rounded">nc -z</code> с таймаутом</p>
                          <p>• Архивация без полного пути (<code className="bg-gray-700 px-1 rounded">tar -C</code>)</p>
                          <p>• Два варианта автозапуска: cron и systemd timer</p>
                          <p>• Случайный дрейф таймера для снижения пиковой нагрузки</p>
                        </>
                      )}
                      {lab.id === 2 && (
                        <>
                          <p>• Polling через <code className="bg-gray-700 px-1 rounded">ps</code> с ассоциативным массивом PID</p>
                          <p>• eBPF через <code className="bg-gray-700 px-1 rounded">bpftrace</code> на tracepoint sys_enter_execve</p>
                          <p>• Два режима: idle (без нагрузки) и loaded (генератор процессов)</p>
                          <p>• Результат: ~82% пропущенных событий при polling</p>
                          <p>• Точное совпадение eBPF-счётчика с фактическим числом запусков</p>
                        </>
                      )}
                      {lab.id === 3 && (
                        <>
                          <p>• 6 счётчиков ядра (8 серий метрик) через BCC/eBPF</p>
                          <p>• Кастомный коллектор prometheus_client (без node_exporter)</p>
                          <p>• Docker: Prometheus + Grafana с provisioning</p>
                          <p>• 8 панелей дашборда с PromQL-запросами (rate)</p>
                          <p>• host-gateway для доступа контейнеров к хостовому экспортёру</p>
                        </>
                      )}
                    </div>
                  </div>
                </>
              )
            })()}
          </div>
        )}

        {/* Summary table */}
        <div className="mt-8 bg-gray-800 rounded-xl border border-gray-700 overflow-hidden">
          <div className="px-6 py-4 border-b border-gray-700">
            <h3 className="text-lg font-semibold text-white">Общая сводка</h3>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead>
                <tr className="bg-gray-750 text-gray-400">
                  <th className="px-6 py-3 text-left font-medium">№</th>
                  <th className="px-6 py-3 text-left font-medium">Работа</th>
                  <th className="px-6 py-3 text-left font-medium">Папка</th>
                  <th className="px-6 py-3 text-left font-medium">Файлов</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-gray-700">
                {labWorks.map((lab) => (
                  <tr key={lab.id} className="hover:bg-gray-750">
                    <td className="px-6 py-3 text-blue-400 font-medium">{lab.id}</td>
                    <td className="px-6 py-3 text-gray-200">{lab.title}</td>
                    <td className="px-6 py-3">
                      <code className="text-green-400">{lab.folder}</code>
                    </td>
                    <td className="px-6 py-3 text-gray-300">{lab.files.length}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      </main>

      {/* Footer */}
      <footer className="bg-gray-800 border-t border-gray-700 mt-12">
        <div className="max-w-6xl mx-auto px-6 py-4 text-center text-sm text-gray-500">
          Администрирование серверов • Петров И.С. • ИКС-23-2Б • 2026
        </div>
      </footer>
    </div>
  )
}

export default App
