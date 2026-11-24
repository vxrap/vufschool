class SeoController < ApplicationController
  def robots
    body = <<~TXT
      User-agent: *
      Disallow: /admin
      Disallow: /api/
      Sitemap: #{request.base_url}/sitemap.xml
    TXT
    render plain: body
  end

  def sitemap
    @pages = [ root_url, privacy_url, offer_url ]
    render formats: :xml
  end
end
