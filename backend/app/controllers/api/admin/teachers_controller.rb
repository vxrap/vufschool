class Api::Admin::TeachersController < Api::Admin::BaseController
  before_action :set_teacher, only: %i[show update destroy]

  def index
    render json: { teachers: Teacher.ordered.includes(:subjects, photo_attachment: :blob).map { AdminJson.teacher(it) } }
  end

  def show
    render json: { teacher: AdminJson.teacher(@teacher) }
  end

  def create
    teacher = Teacher.create!(teacher_params)
    render json: { teacher: AdminJson.teacher(teacher) }, status: :created
  end

  def update
    @teacher.update!(teacher_params)
    render json: { teacher: AdminJson.teacher(@teacher.reload) }
  end

  def destroy
    @teacher.destroy!
    head :no_content
  end

  def reorder
    Teacher.reorder!(params.require(:ids))
    index
  end

  private
    def set_teacher
      @teacher = Teacher.find(params[:id])
    end

    def teacher_params
      permitted = params.require(:teacher).permit(:name, :short_name, :initials, :details_label, :published,
                                                  highlights: [], details: %i[title text], subject_ids: [])
      permitted[:subject_ids] = Subject.where(id: permitted[:subject_ids]).pluck(:id) if permitted.key?(:subject_ids)
      permitted
    end
end
