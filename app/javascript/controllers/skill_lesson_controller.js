import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["checklistCount", "question", "quizScore", "template", "copyStatus"]

  updateChecklist() {
    const items = [...this.element.querySelectorAll('.skill-checklist-items input[type="checkbox"]')]
    const checked = items.filter((item) => item.checked).length
    this.checklistCountTarget.textContent = `${checked} of ${items.length} checked`
  }

  answer(event) {
    const question = event.currentTarget.closest('[data-skill-lesson-target~="question"]')
    const selectedAnswer = Number(event.currentTarget.dataset.answer)
    const isCorrect = selectedAnswer === Number(question.dataset.correct)

    question.querySelectorAll(".skill-quiz-options button").forEach((button) => {
      button.classList.remove("is-selected", "is-correct", "is-incorrect")
    })
    event.currentTarget.classList.add("is-selected", isCorrect ? "is-correct" : "is-incorrect")
    question.dataset.answered = "true"
    question.dataset.isCorrect = String(isCorrect)
    question.querySelector(".skill-quiz-feedback").textContent = isCorrect
      ? question.dataset.explanation
      : `Not quite. ${question.dataset.explanation}`

    const answered = this.questionTargets.filter((item) => item.dataset.answered === "true").length
    const correct = this.questionTargets.filter((item) => item.dataset.isCorrect === "true").length
    this.quizScoreTarget.textContent = `${answered} answered · ${correct} correct`
  }

  async copyTemplate() {
    try {
      await navigator.clipboard.writeText(this.templateTarget.innerText)
      this.copyStatusTarget.textContent = "Template copied."
    } catch (error) {
      this.copyStatusTarget.textContent = "Clipboard access is unavailable. Select and copy the template instead."
    }
  }
}
