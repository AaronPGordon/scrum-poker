class Ticket < ApplicationRecord
  # Associations
  belongs_to :room
  has_many :estimations, dependent: :destroy

  # Validations
  validates :title, presence: true
  validates :jira_link, presence: true, format: { with: %r{\Ahttps?://.*jira.*}, message: "must be a valid Jira URL" }

  # Fibonacci sequence for story points
  FIBONACCI_POINTS = [1, 2, 3, 5, 8, 13, 21].freeze

  # Instance methods
  def final_estimate
    return nil if estimations.empty?
    
    # Calculate the average and round to nearest Fibonacci number
    avg = estimations.average(:value).to_f
    FIBONACCI_POINTS.min_by { |points| (points - avg).abs }
  end

  def estimation_complete?
    room.status == 'revealed'
  end

  def estimates_count
    estimations.count
  end

  def estimated_by?(user_id)
    estimations.exists?(user_id: user_id)
  end
end
