(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 537)
         (= (citythreat city2) 83)
         (= (citythreat city3) 152)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 35)
         (route city0 city1)
         (= (timeTerre city1 city0) 35)
         (route city1 city0)
         (= (timeTerre city4 city1) 35)
         (route city4 city1)
         (= (timeTerre city1 city4) 35)
         (route city1 city4)
         (= (timeTerre city1 city2) 60)
         (route city1 city2)
         (= (timeTerre city1 city3) 2)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 28)
         (route city0 city2)
         (= (timeTerre city2 city0) 28)
         (route city2 city0)
         (= (timeTerre city4 city2) 28)
         (route city4 city2)
         (= (timeTerre city2 city4) 28)
         (route city2 city4)
         (= (timeTerre city2 city1) 60)
         (route city2 city1)
         (= (timeTerre city2 city3) 62)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 37)
         (route city0 city3)
         (= (timeTerre city3 city0) 37)
         (route city3 city0)
         (= (timeTerre city4 city3) 37)
         (route city4 city3)
         (= (timeTerre city3 city4) 37)
         (route city3 city4)
         (= (timeTerre city3 city1) 2)
         (route city3 city1)
         (= (timeTerre city3 city2) 62)
         (route city3 city2)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city4)
         (at person2 city4)
         (at plane1 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 35 28 37 
; Costs : 
; 537 83 152 
; Central flights : 
; 0 60 2 
; 60 0 62 
; 2 62 0 