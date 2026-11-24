require "net/http"

# Минимальный клиент Telegram Bot API (только sendMessage). Токен не попадает в логи и ошибки.
class TelegramClient
  class Error < StandardError; end

  API_HOST = "api.telegram.org"

  def initialize(token)
    @token = token
  end

  def send_message(chat_id, text)
    http = Net::HTTP.new(API_HOST, 443)
    http.use_ssl = true
    http.open_timeout = 5
    http.read_timeout = 10

    request = Net::HTTP::Post.new("/bot#{@token}/sendMessage", "Content-Type" => "application/json")
    request.body = { chat_id: chat_id, text: text, disable_web_page_preview: true }.to_json
    response = http.request(request)
    body = JSON.parse(response.body) rescue {}
    raise Error, (body["description"].presence || "HTTP #{response.code}") unless response.is_a?(Net::HTTPSuccess) && body["ok"]

    body
  rescue Timeout::Error, IOError, SystemCallError, SocketError, OpenSSL::SSL::SSLError, Net::HTTPBadResponse, Net::ProtocolError => e
    # Любая сетевая ошибка превращается в Error: уведомления в другие чаты и письмо всё равно уходят.
    raise Error, "Telegram недоступен (#{e.class.name.demodulize})"
  end
end
