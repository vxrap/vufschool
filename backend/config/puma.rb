# This configuration file will be evaluated by Puma. The top-level methods that
# are invoked here are part of Puma's configuration DSL. For more information
# about methods provided by the DSL, see https://puma.io/puma/Puma/DSL.html.
#
# Puma starts a configurable number of processes (workers) and each process
# serves each request in a thread from an internal thread pool.
#
# You can control the number of workers using ENV["WEB_CONCURRENCY"]. You
# should only set this value when you want to run 2 or more workers. The
# default is already 1. You can set it to `auto` to automatically start a worker
# for each available processor.
#
# The ideal number of threads per worker depends both on how much time the
# application spends waiting for IO operations and on how much you wish to
# prioritize throughput over latency.
#
# As a rule of thumb, increasing the number of threads will increase how much
# traffic a given process can handle (throughput), but due to CRuby's
# Global VM Lock (GVL) it has diminishing returns and will degrade the
# response time (latency) of the application.
#
# The default is set to 3 threads as it's deemed a decent compromise between
# throughput and latency for the average Rails application.
#
# Any libraries that use a connection pool or another resource pool should
# be configured to provide at least as many connections as the number of
# threads. This includes Active Record's `pool` parameter in `database.yml`.
threads_count = ENV.fetch("RAILS_MAX_THREADS", 3)
threads threads_count, threads_count

# Предел тела запроса. Основной — у Thruster: MAX_REQUEST_BODY = 12 МБ в Dockerfile (фото до 10 МБ + multipart).
# У Puma он чуть выше, чтобы за Thruster клиент стабильно получал 413 от Thruster, а не обрыв соединения.
# Без Thruster (разработка, иной запуск) это последний рубеж: больше — 413 до разбора параметров.
http_content_length_limit 16 * 1024 * 1024

# Порт задаёт Thruster (переменная PORT), адрес — rails server. В продовом образе BINDING=127.0.0.1
# (см. Dockerfile): к Puma нельзя обратиться в обход Thruster. В разработке — bin/rails server -b 0.0.0.0.
# Директива bind здесь не сработала бы: адрес и порт из rails server перекрывают этот файл.
port ENV.fetch("PORT", 3000)

# Allow puma to be restarted by `bin/rails restart` command.
plugin :tmp_restart

# Задачи (уведомления о заявках, удаление файлов, ежедневная уборка) выполняет Solid Queue внутри Puma.
# В продовом образе включено (Dockerfile); SOLID_QUEUE_IN_PUMA=false — если задачи выполняет отдельный bin/jobs.
plugin :solid_queue if %w[1 true yes].include?(ENV.fetch("SOLID_QUEUE_IN_PUMA", "").strip.downcase)

# Specify the PID file. Defaults to tmp/pids/server.pid in development.
# In other environments, only set the PID file if requested.
pidfile ENV["PIDFILE"] if ENV["PIDFILE"]
