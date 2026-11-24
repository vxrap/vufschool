class Api::Admin::TeacherPhotosController < Api::Admin::BaseController
  rate_limit to: 30, within: 10.minutes, only: :create, with: :rate_limited, name: "photo-upload", by: -> { current_user&.id }

  def create
    teacher = Teacher.find(params[:teacher_id])
    processed = PhotoProcessor.call(params.require(:photo))
    File.open(processed.path, "rb") do |file|
      teacher.photo.attach(io: file, filename: "teacher-#{teacher.id}-#{SecureRandom.hex(4)}.jpg",
                           content_type: "image/jpeg", identify: false)
    end
    render json: { teacher: AdminJson.teacher(teacher.reload) }, status: :created
  rescue PhotoProcessor::Error => e
    render_error(:unprocessable_content, e.message)
  ensure
    processed&.close!
  end

  def destroy
    teacher = Teacher.find(params[:teacher_id])
    teacher.photo.purge_later if teacher.photo.attached?
    render json: { teacher: AdminJson.teacher(teacher.reload) }
  end
end
