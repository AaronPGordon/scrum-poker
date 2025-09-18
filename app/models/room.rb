class Room < ApplicationRecord
  # Constants
  STATUSES = %w[active closed].freeze

  # Validations
  validates :name, presence: true
  validates :join_code, presence: true, uniqueness: true
  validates :host_id, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }

  # Callbacks
  before_validation :generate_join_code, on: :create
  before_validation :set_default_status, on: :create

  # Scopes
  scope :active, -> { where(status: 'active') }

  private

  def generate_join_code
    return if join_code.present?

    loop do
      self.join_code = SecureRandom.alphanumeric(6).upcase
      break unless Room.exists?(join_code: join_code)
    end
  end

  def set_default_status
    self.status ||= 'active'
  end
end