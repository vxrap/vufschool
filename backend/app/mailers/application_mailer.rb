class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAIL_FROM", "VUF School <no-reply@localhost>")
  layout "mailer"
end
