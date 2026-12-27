module Judging
  class EvaluationsController < ApplicationController
    def create
      save_evaluation(finalize: params[:submit] == "1")
    end

    def update
      save_evaluation(finalize: params[:submit] == "1")
    end

    private

    def save_evaluation(finalize:)
      judge = Judge.where(user_id: current_user.id, status: "approved").first
      allocation = SubmissionAllocation.where(id: params[:allocation_id], judge_id: judge&.id).first
      return head :not_found unless allocation

      result = EvaluationService.save(
        actor: current_user,
        allocation:,
        params: evaluation_params,
        finalize:
      )
      if result.success?
        redirect_to judge_submission_review_path(allocation.submission_id), notice: finalize ? "Evaluation submitted." : "Evaluation draft saved."
      else
        redirect_to judge_submission_review_path(allocation.submission_id), alert: result.errors.to_sentence
      end
    end

    def evaluation_params
      params.permit(:feedback, :strengths, :weaknesses, :improvement_suggestions, :recommendation, scores: {}).to_h.symbolize_keys
    end
  end
end
