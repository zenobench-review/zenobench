(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 7)
         (= (citythreat city2) 6)
         (= (citythreat city3) 6)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 164)
         (route city0 city1)
         (= (timeTerre city1 city0) 164)
         (route city1 city0)
         (= (timeTerre city4 city1) 189)
         (route city4 city1)
         (= (timeTerre city1 city4) 189)
         (route city1 city4)
         (= (timeTerre city1 city2) 38)
         (route city1 city2)
         (= (timeTerre city1 city3) 117)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 141)
         (route city0 city2)
         (= (timeTerre city2 city0) 141)
         (route city2 city0)
         (= (timeTerre city4 city2) 226)
         (route city4 city2)
         (= (timeTerre city2 city4) 226)
         (route city2 city4)
         (= (timeTerre city2 city1) 38)
         (route city2 city1)
         (= (timeTerre city2 city3) 155)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 267)
         (route city0 city3)
         (= (timeTerre city3 city0) 267)
         (route city3 city0)
         (= (timeTerre city4 city3) 100)
         (route city4 city3)
         (= (timeTerre city3 city4) 100)
         (route city3 city4)
         (= (timeTerre city3 city1) 117)
         (route city3 city1)
         (= (timeTerre city3 city2) 155)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at person3 city4)
         (at person4 city4)
         (at person5 city4)
         (at person6 city4)
         (at person7 city4)
         (at person8 city4)
         (at plane1 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 164 141 267 
; Durations (C_G side) : 
; 189 226 100 
; Costs : 
; 7 6 6 
; Central flights : 
; 0 38 117 
; 38 0 155 
; 117 155 0 