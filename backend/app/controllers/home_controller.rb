class HomeController < ApplicationController
  # Яндекс Метрика подключается только если в админке указан номер счётчика.
  content_security_policy do |policy|
    if site.yandex_metrika_id.present?
      metrika = "https://mc.yandex.ru"
      policy.script_src :self, metrika
      policy.img_src :self, :data, :blob, metrika
      policy.connect_src :self, metrika
      policy.frame_src :self, metrika
    end
  end

  def show
    @subjects = Subject.published.ordered.includes(teachers: { photo_attachment: { blob: :variant_records } }).to_a
    @teachers = Teacher.published.ordered.includes(:subjects, photo_attachment: { blob: :variant_records }).to_a
    @reviews = Review.published.ordered.to_a
    @faq = FaqItem.published.ordered.to_a
    @form_token = FormToken.generate
  end
end
