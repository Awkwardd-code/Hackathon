module Authentication
  ServiceResult = Struct.new(:success, :code, :value, keyword_init: true) do
    def success?
      success
    end

    def self.success(value: nil, code: :ok)
      new(success: true, code: code, value: value)
    end

    def self.failure(code:, value: nil)
      new(success: false, code: code, value: value)
    end
  end
end
