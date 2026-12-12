(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 - person
            city0 city1 city2 city3 city4 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 7)
         (= (citythreat city2) 0)
         (= (citythreat city3) 3)
         (= (citythreat city4) 0)
         
; city1
         (= (timeTerre city0 city1) 327)
         (route city0 city1)
         (= (timeTerre city1 city0) 327)
         (route city1 city0)
         (= (timeTerre city4 city1) 127)
         (route city4 city1)
         (= (timeTerre city1 city4) 127)
         (route city1 city4)
         (= (timeTerre city1 city2) 70)
         (route city1 city2)
         (= (timeTerre city1 city3) 32)
         (route city1 city3)
         
; city2
         (= (timeTerre city0 city2) 387)
         (route city0 city2)
         (= (timeTerre city2 city0) 387)
         (route city2 city0)
         (= (timeTerre city4 city2) 189)
         (route city4 city2)
         (= (timeTerre city2 city4) 189)
         (route city2 city4)
         (= (timeTerre city2 city1) 70)
         (route city2 city1)
         (= (timeTerre city2 city3) 60)
         (route city2 city3)
         
; city3
         (= (timeTerre city0 city3) 356)
         (route city0 city3)
         (= (timeTerre city3 city0) 356)
         (route city3 city0)
         (= (timeTerre city4 city3) 157)
         (route city4 city3)
         (= (timeTerre city3 city4) 157)
         (route city3 city4)
         (= (timeTerre city3 city1) 32)
         (route city3 city1)
         (= (timeTerre city3 city2) 60)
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
         (at person9 city0)
         (at person10 city0)
         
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
         (at person9 city4)
         (at person10 city4)
         (at plane1 city4)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 327 387 356 
; Durations (C_G side) : 
; 127 189 157 
; Costs : 
; 7 0 3 
; Central flights : 
; 0 70 32 
; 70 0 60 
; 32 60 0 