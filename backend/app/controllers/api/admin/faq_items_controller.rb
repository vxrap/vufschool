class Api::Admin::FaqItemsController < Api::Admin::BaseController
  before_action :set_item, only: %i[update destroy]

  def index
    render json: { faq_items: FaqItem.ordered.map { AdminJson.faq_item(it) } }
  end

  def create
    item = FaqItem.create!(item_params)
    render json: { faq_item: AdminJson.faq_item(item) }, status: :created
  end

  def update
    @item.update!(item_params)
    render json: { faq_item: AdminJson.faq_item(@item) }
  end

  def destroy
    @item.destroy!
    head :no_content
  end

  def reorder
    FaqItem.reorder!(params.require(:ids))
    index
  end

  private
    def set_item
      @item = FaqItem.find(params[:id])
    end

    def item_params
      params.require(:faq_item).permit(:question, :answer, :published)
    end
end
