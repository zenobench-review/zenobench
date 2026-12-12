(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 - person
            city0 city1 city2 city3 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 10)
         (= (citythreat city2) 4)
         (= (citythreat city3) 0)
         
; city1
         (= (timeTerre city0 city1) 277)
         (route city0 city1)
         (= (timeTerre city1 city0) 277)
         (route city1 city0)
         (= (timeTerre city3 city1) 277)
         (route city3 city1)
         (= (timeTerre city1 city3) 277)
         (route city1 city3)
         (= (timeTerre city1 city2) 533)
         (route city1 city2)
         
; city2
         (= (timeTerre city0 city2) 293)
         (route city0 city2)
         (= (timeTerre city2 city0) 293)
         (route city2 city0)
         (= (timeTerre city3 city2) 293)
         (route city3 city2)
         (= (timeTerre city2 city3) 293)
         (route city2 city3)
         (= (timeTerre city2 city1) 533)
         (route city2 city1)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         
)
(:goal (and 
         (at person1 city3)
         (at person2 city3)
         (at person3 city3)
         (at plane1 city3)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations : 
; 277 293 
; Costs : 
; 10 4 
; Central flights : 
; 0 533 
; 533 0 