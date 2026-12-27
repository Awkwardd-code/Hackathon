class PlatformSetting
  include ApplicationModel

  field :key, type: String
  field :value, type: String
  field :description, type: String

  validates :key, presence: true, uniqueness: true
  index({ key: 1 }, { unique: true })

  def self.read(key, default: nil)
    where(key: key).first&.value.presence || default
  end

  def self.write!(key, value, description: nil)
    setting = where(key: key).first || new(key:)
    setting.value = value.to_s
    setting.description = description if description.present?
    setting.save!
    setting
  end
end
