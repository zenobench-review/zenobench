(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 185)
         (= (citythreat city2) 890)
         (= (citythreat city3) 0)
         
; city1
         (= (timeTerre city0 city1) 10)
         (route city0 city1)
         (= (timeTerre city1 city0) 10)
         (route city1 city0)
         (= (timeTerre city3 city1) 20)
         (route city3 city1)
         (= (timeTerre city1 city3) 20)
         (route city1 city3)
         (= (timeTerre city1 city2) 7)
         (route city1 city2)
         
; city2
         (= (timeTerre city0 city2) 16)
         (route city0 city2)
         (= (timeTerre city2 city0) 16)
         (route city2 city0)
         (= (timeTerre city3 city2) 14)
         (route city3 city2)
         (= (timeTerre city2 city3) 14)
         (route city2 city3)
         (= (timeTerre city2 city1) 7)
         (route city2 city1)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city3)
         (at person2 city3)
         (at person3 city3)
         (at person4 city3)
         (at plane1 city3)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 10 16 
; Durations (C_G side) : 
; 20 14 
; Costs : 
; 185 890 
; Central flights : 
; 0 7 
; 7 0 