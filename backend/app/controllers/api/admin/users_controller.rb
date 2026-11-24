class Api::Admin::UsersController < Api::Admin::BaseController
  before_action :require_admin!
  before_action :set_user, only: %i[update destroy]

  LAST_ADMIN = "Должен остаться хотя бы один активный администратор".freeze

  def index
    render json: { users: User.order(:created_at).map { AdminJson.user(it) } }
  end

  def create
    user = User.create!(params.require(:user).permit(:email_address, :name, :role, :password))
    render json: { user: AdminJson.user(user) }, status: :created
  end

  def update
    attributes = params.require(:user).permit(:name, :role, :active, :password)
    attributes.delete(:password) if attributes[:password].blank?

    if @user == current_user && attributes.key?(:password)
      return render_error(:unprocessable_content, "Свой пароль меняется в профиле — там нужен текущий пароль")
    end

    error = nil
    User.transaction do
      # Блокировка строк администраторов: две одновременные правки не оставят систему без администратора.
      lock_active_admins
      @user.reload.assign_attributes(attributes)
      if @user == current_user && (!@user.active? || !@user.admin?)
        error = "Нельзя отключить себя или снять с себя права администратора"
      elsif @user.role_was == "admin" && @user.active_was && (!@user.admin? || !@user.active?) && no_other_admins?(@user)
        error = LAST_ADMIN
      else
        @user.save!
        # Смена пароля или отключение — завершаем все сессии пользователя.
        @user.sessions.destroy_all if @user.saved_change_to_password_digest? || @user.saved_change_to_active?(to: false)
      end
      raise ActiveRecord::Rollback if error
    end
    return render_error(:unprocessable_content, error) if error

    render json: { user: AdminJson.user(@user) }
  end

  def destroy
    return render_error(:unprocessable_content, "Нельзя удалить себя") if @user == current_user

    deleted = User.transaction do
      lock_active_admins
      next false if @user.reload.last_active_admin?

      @user.destroy!
    end
    return render_error(:unprocessable_content, LAST_ADMIN) unless deleted

    head :no_content
  end

  private
    def set_user
      @user = User.find(params[:id])
    end

    def lock_active_admins
      User.active.where(role: "admin").order(:id).lock.load
    end

    def no_other_admins?(user)
      User.active.where(role: "admin").where.not(id: user.id).none?
    end
end
