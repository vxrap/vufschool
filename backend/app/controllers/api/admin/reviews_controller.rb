class Api::Admin::ReviewsController < Api::Admin::BaseController
  before_action :set_review, only: %i[update destroy]

  def index
    render json: { reviews: Review.ordered.map { AdminJson.review(it) } }
  end

  def create
    review = Review.create!(review_params)
    render json: { review: AdminJson.review(review) }, status: :created
  end

  def update
    @review.update!(review_params)
    render json: { review: AdminJson.review(@review) }
  end

  def destroy
    @review.destroy!
    head :no_content
  end

  def reorder
    Review.reorder!(params.require(:ids))
    index
  end

  private
    def set_review
      @review = Review.find(params[:id])
    end

    def review_params
      params.require(:review).permit(:author_name, :author_caption, :body, :rating, :example, :published)
    end
end
