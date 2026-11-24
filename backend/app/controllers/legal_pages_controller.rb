class LegalPagesController < ApplicationController
  def show
    @page = Page.for(params[:slug])
    # Разметка собирается один раз на каждую версию текста, а не на каждый анонимный запрос.
    key = [ "legal-page-html", MarkdownRenderer::VERSION, Digest::SHA256.hexdigest(@page.body.to_s) ]
    @html = Rails.cache.fetch(key, expires_in: 1.week) { MarkdownRenderer.render(@page.body).to_str }.html_safe # rubocop:disable Rails/OutputSafety
  end
end
