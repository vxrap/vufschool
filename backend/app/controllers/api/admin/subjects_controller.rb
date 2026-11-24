class Api::Admin::SubjectsController < Api::Admin::BaseController
  before_action :set_subject, only: %i[show update destroy]

  def index
    render json: { subjects: Subject.ordered.includes(:teachers).map { AdminJson.subject(it) } }
  end

  def show
    render json: { subject: AdminJson.subject(@subject) }
  end

  def create
    subject = Subject.create!(subject_params)
    render json: { subject: AdminJson.subject(subject) }, status: :created
  end

  def update
    @subject.update!(subject_params)
    render json: { subject: AdminJson.subject(@subject.reload) }
  end

  def destroy
    @subject.destroy!
    head :no_content
  end

  def reorder
    Subject.reorder!(params.require(:ids))
    index
  end

  private
    def set_subject
      @subject = Subject.find(params[:id])
    end

    def subject_params
      permitted = params.require(:subject).permit(:key, :name, :tab_label, :accusative, :school_note, :published,
                                                  topics: [], teacher_ids: [])
      permitted[:teacher_ids] = Teacher.where(id: permitted[:teacher_ids]).pluck(:id) if permitted.key?(:teacher_ids)
      permitted
    end
end
