class EvaluationService
  Result = Struct.new(:success?, :evaluation, :errors, keyword_init: true)

  class << self
    def save(actor:, allocation:, params:, finalize: false)
      judge = allocation&.judge
      submission = allocation&.submission
      return Result.new(success?: false, errors: [ "Submission allocation was not found." ]) unless allocation && judge && submission
      return Result.new(success?: false, errors: [ "Judge account is not approved." ]) unless judge.status == "approved"
      return Result.new(success?: false, errors: [ "Judge account is not active." ]) unless judge.user_id == actor.id
      return Result.new(success?: false, errors: [ "A conflict declaration blocks this evaluation." ]) if conflict_blocks?(judge, submission)

      evaluation = Evaluation.where(judge_id: judge.id, submission_id: submission.id).first ||
                   Evaluation.new(judge:, submission:)
      if evaluation.persisted? && %w[submitted finalized].include?(evaluation.status)
        return Result.new(success?: false, errors: [ "Final evaluations cannot be overwritten." ])
      end

      criteria = normalized_criteria(submission.hackathon)
      scores = params[:scores].is_a?(Hash) ? params[:scores] : {}
      score_errors = validate_scores(criteria, scores)
      return Result.new(success?: false, errors: score_errors) if score_errors.any?

      evaluation.assign_attributes(
        feedback: params[:feedback],
        strengths: params[:strengths],
        weaknesses: params[:weaknesses],
        improvement_suggestions: params[:improvement_suggestions],
        recommendation: params[:recommendation],
        criteria_version: criteria_version(submission.hackathon),
        submission_version: submission.version
      )
      evaluation.scores.clear
      criteria.each do |criterion|
        key = criterion["name"].to_s
        raw_value = scores[key] || scores[key.to_sym]
        next if raw_value.blank?

        evaluation.scores.build(
          criterion: key,
          value: Float(raw_value, exception: false),
          weight: Float(criterion["weight"], exception: false),
          minimum: Float(criterion["minimum"] || 0, exception: false),
          maximum: Float(criterion["maximum"] || 100, exception: false),
          required: criterion["required"] != false
        )
      end

      evaluation.weighted_score = weighted_score(evaluation.scores)
      if finalize
        evaluation.status = "finalized"
        evaluation.final_submitted_at = Time.current
        allocation.update!(status: "completed", completed_at: Time.current)
      else
        evaluation.status = "draft"
      end

      if evaluation.save
        Result.new(success?: true, evaluation:, errors: [])
      else
        Result.new(success?: false, evaluation:, errors: evaluation.errors.full_messages)
      end
    end

    def weighted_score(scores)
      usable = scores.select { |score| score.weight.present? && score.weight.positive? && score.maximum.present? && score.maximum.positive? }
      total_weight = usable.sum { |score| score.weight }
      return 0.0 if total_weight.zero?

      usable.sum { |score| (score.value.to_f / score.maximum.to_f) * score.weight } / total_weight * 100
    end

    def normalized_criteria(hackathon)
      Array(hackathon&.judging_settings&.[]("criteria")).filter_map { |criterion| criterion if criterion.is_a?(Hash) }
    end

    def criteria_version(hackathon)
      Digest::SHA256.hexdigest(normalized_criteria(hackathon).to_json)
    end

    def validate_scores(criteria, scores)
      errors = []
      criteria.each do |criterion|
        name = criterion["name"].to_s
        minimum = Float(criterion["minimum"] || 0, exception: false)
        maximum = Float(criterion["maximum"] || 100, exception: false)
        value = scores[name] || scores[name.to_sym]
        if value.blank? && criterion["required"] != false
          errors << "#{name} is required."
          next
        end
        next if value.blank?

        number = Float(value, exception: false)
        errors << "#{name} must be a number." if number.nil?
        errors << "#{name} must be between #{minimum} and #{maximum}." if number && (number < minimum || number > maximum)
      end
      errors
    end

    def conflict_blocks?(judge, submission)
      ConflictDeclaration.where(judge_id: judge.id, hackathon_id: submission.hackathon_id, review_status: "accepted").any? do |conflict|
        conflict.submission_id.blank? || conflict.submission_id == submission.id
      end
    end
  end
end
