class User < ApplicationRecord
  ROLES = %w[admin manager].freeze
  MIN_PASSWORD_LENGTH = 10

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :lead_events, dependent: :nullify

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :name, with: ->(n) { n.squish }

  validates :email_address, presence: true, uniqueness: true, length: { maximum: 254 },
                            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :name, presence: true, length: { maximum: 100 }
  validates :role, inclusion: { in: ROLES }
  validates :active, inclusion: { in: [ true, false ] }
  validates :password, length: { minimum: MIN_PASSWORD_LENGTH }, allow_nil: true

  scope :active, -> { where(active: true) }

  def admin?
    role == "admin"
  end

  # Последний активный администратор не может потерять доступ к управлению.
  def last_active_admin?
    admin? && active? && User.active.where(role: "admin").where.not(id: id).none?
  end
end
