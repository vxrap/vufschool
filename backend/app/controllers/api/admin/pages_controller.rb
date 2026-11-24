class Api::Admin::PagesController < Api::Admin::BaseController
  def index
    render json: { pages: Page::SLUGS.keys.map { AdminJson.page(Page.for(it)) } }
  end

  def show
    render json: { page: AdminJson.page(find_page) }
  end

  def update
    page = find_page
    page.update!(params.require(:page).permit(:title, :body))
    render json: { page: AdminJson.page(page) }
  end

  private
    def find_page
      slug = params[:slug].to_s
      raise ActiveRecord::RecordNotFound unless Page::SLUGS.key?(slug)

      Page.for(slug)
    end
end
