import Foundation
import Combine

class WorkoutViewModel: ObservableObject {
    @Published var sets: [WorkoutSet] = [WorkoutSet(), WorkoutSet(), WorkoutSet()]
}
