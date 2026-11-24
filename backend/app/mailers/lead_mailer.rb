class LeadMailer < ApplicationMailer
  def new_lead(lead, recipients)
    @lead = lead
    @text = LeadNotifier.new(lead).message
    mail to: recipients, subject: "Новая заявка №#{lead.id}: #{lead.name}"
  end
end
