//
//  QuotesService.swift
//  LiftTrack
//

import Foundation
import Combine

struct Quote: Codable {
    let text: String
    let author: String
    let context: String
}

enum QuotesService {
    private static let quotes: [Quote] = [
        Quote(text: "The last three or four reps is what makes the muscle grow. This area of pain divides the champion from someone else who is not a champion.", author: "Arnold Schwarzenegger", context: "bodybuilding"),
        Quote(text: "Blood, sweat, and respect. First two you give, last one you earn.", author: "Dwayne Johnson", context: "mindset"),
        Quote(text: "If it doesn't challenge you, it won't change you.", author: "Fred DeVito", context: "mindset"),
        Quote(text: "Strength does not come from physical capacity. It comes from an indomitable will.", author: "Mahatma Gandhi", context: "mindset"),
        Quote(text: "The pain you feel today will be the strength you feel tomorrow.", author: "Unknown", context: "mindset"),
        Quote(text: "Discipline is doing what needs to be done when you don't want to do it.", author: "Unknown", context: "mindset"),
        Quote(text: "I hated every minute of training, but I said, don't quit. Suffer now and live the rest of your life as a champion.", author: "Muhammad Ali", context: "passion"),
        Quote(text: "The only bad workout is the one that didn't happen.", author: "Unknown", context: "consistency"),
        Quote(text: "Your body can stand almost anything. It's your mind you need to convince.", author: "Unknown", context: "mindset"),
        Quote(text: "Success isn't always about greatness. It's about consistency.", author: "Dwayne Johnson", context: "consistency"),
        Quote(text: "Train like a beast, look like a beauty.", author: "Unknown", context: "bodybuilding"),
        Quote(text: "No pain, no gain. Shut up and train.", author: "Ronnie Coleman", context: "strength"),
        Quote(text: "Everybody wants to be a bodybuilder, but don't nobody want to lift no heavy-ass weights.", author: "Ronnie Coleman", context: "strength"),
        Quote(text: "The back is the foundation of all upper body strength.", author: "Dorian Yates", context: "back"),
        Quote(text: "Nobody cares how much you can lift. Train for yourself.", author: "Unknown", context: "mindset"),
        Quote(text: "You don't have to be extreme, just consistent.", author: "Unknown", context: "consistency"),
        Quote(text: "I don't count my sit-ups. I only start counting when it starts hurting.", author: "Muhammad Ali", context: "passion"),
        Quote(text: "The only way to define your limits is by going beyond them.", author: "Arthur C. Clarke", context: "mindset"),
        Quote(text: "Champions aren't made in gyms. Champions are made from something they have deep inside.", author: "Muhammad Ali", context: "passion"),
        Quote(text: "The mind is the limit. As long as the mind can envision something, you can do it.", author: "Arnold Schwarzenegger", context: "mindset"),
        Quote(text: "The difference between the impossible and the possible lies in a person's determination.", author: "Tommy Lasorda", context: "mindset"),
        Quote(text: "Failure is not the opposite of success; it's part of success.", author: "Arianna Huffington", context: "mindset"),
        Quote(text: "I run. I lift. I conquer.", author: "Unknown", context: "strength"),
        Quote(text: "The squats will continue until morale improves.", author: "Unknown", context: "legs"),
        Quote(text: "Deadlifts: because sometimes you need to pick heavy stuff up and put it down.", author: "Unknown", context: "strength"),
        Quote(text: "Be stronger than your excuses.", author: "Unknown", context: "mindset"),
        Quote(text: "Fall in love with the process and the results will come.", author: "Unknown", context: "consistency"),
        Quote(text: "The only bad workout is the one you skipped.", author: "Unknown", context: "consistency"),
        Quote(text: "Train like an athlete, eat like a nutritionist, sleep like a baby.", author: "Unknown", context: "bodybuilding"),
        Quote(text: "You are one workout away from a good mood.", author: "Unknown", context: "mindset"),
        Quote(text: "Excellence is not a destination; it's a continuous journey.", author: "Brian Tracy", context: "mindset"),
        Quote(text: "The harder you work, the luckier you get.", author: "Gary Player", context: "passion"),
        Quote(text: "Do what you have to do until you can do what you want to do.", author: "Oprah Winfrey", context: "mindset"),
        Quote(text: "I've failed over and over. That is why I succeed.", author: "Michael Jordan", context: "mindset"),
        Quote(text: "The only one who can tell you 'you can't' is you. And you don't have to listen.", author: "Nike", context: "mindset"),
        Quote(text: "Don't limit your challenges. Challenge your limits.", author: "Unknown", context: "mindset"),
        Quote(text: "When you feel like quitting, think about why you started.", author: "Unknown", context: "mindset"),
        Quote(text: "Pressure is a privilege.", author: "Billie Jean King", context: "mindset"),
        Quote(text: "I am building a fire, and every day I train, I add more fuel.", author: "Miyamoto Musashi", context: "consistency"),
        Quote(text: "The legs feed the wolf.", author: "Herb Brooks", context: "legs"),
        Quote(text: "Know your why.", author: "Simon Sinek", context: "mindset"),
        Quote(text: "It never gets easier. You just get stronger.", author: "Unknown", context: "mindset"),
        Quote(text: "Train insane or remain the same.", author: "Unknown", context: "passion"),
        Quote(text: "You're only one workout away from a good mood.", author: "Unknown", context: "mindset"),
        Quote(text: "The pain of discipline is nothing like the pain of regret.", author: "Unknown", context: "mindset"),
        Quote(text: "I don't stop when I'm tired. I stop when I'm done.", author: "Unknown", context: "passion"),
        Quote(text: "The only easy day was yesterday.", author: "Navy SEALs", context: "mindset"),
        Quote(text: "Hustle for that muscle.", author: "Unknown", context: "bodybuilding"),
        Quote(text: "Great things never come from comfort zones.", author: "Unknown", context: "mindset"),
        Quote(text: "Sweat is fat crying.", author: "Unknown", context: "passion"),
        Quote(text: "The body achieves what the mind believes.", author: "Napoleon Hill", context: "mindset"),
        Quote(text: "Wake up. Work out. Look good. Feel great.", author: "Unknown", context: "consistency"),
        Quote(text: "Discipline is the bridge between goals and accomplishment.", author: "Jim Rohn", context: "mindset"),
        Quote(text: "Lift heavy. Live longer.", author: "Unknown", context: "strength"),
        Quote(text: "Sore today, strong tomorrow.", author: "Unknown", context: "mindset"),
        Quote(text: "Train like an animal. Eat like a champion. Sleep like a baby.", author: "Unknown", context: "bodybuilding"),
        Quote(text: "Strong is the new sexy.", author: "Unknown", context: "bodybuilding"),
    ]
    
    static var allQuotes: [Quote] {
        return quotes
    }
    
    static func dailyQuote(for date: Date = Date()) -> Quote {
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
        let index = (dayOfYear - 1) % quotes.count
        return quotes[index]
    }
}
