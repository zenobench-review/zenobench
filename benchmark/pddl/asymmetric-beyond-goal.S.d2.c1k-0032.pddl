(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 845)
         (= (citythreat city2) 892)
         (= (citythreat city3) 609)
         (= (citythreat city4) 144)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 331)
         (route city0 city1)
         (= (timeTerre city1 city0) 331)
         (route city1 city0)
         (= (timeTerre city5 city1) 132)
         (route city5 city1)
         (= (timeTerre city1 city5) 132)
         (route city1 city5)
         (= (timeTerre city1 city2) 19)
         (route city1 city2)
         (= (timeTerre city1 city3) 43)
         (route city1 city3)
         (= (timeTerre city1 city4) 83)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 322)
         (route city0 city2)
         (= (timeTerre city2 city0) 322)
         (route city2 city0)
         (= (timeTerre city5 city2) 124)
         (route city5 city2)
         (= (timeTerre city2 city5) 124)
         (route city2 city5)
         (= (timeTerre city2 city1) 19)
         (route city2 city1)
         (= (timeTerre city2 city3) 45)
         (route city2 city3)
         (= (timeTerre city2 city4) 101)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 366)
         (route city0 city3)
         (= (timeTerre city3 city0) 366)
         (route city3 city0)
         (= (timeTerre city5 city3) 169)
         (route city5 city3)
         (= (timeTerre city3 city5) 169)
         (route city3 city5)
         (= (timeTerre city3 city1) 43)
         (route city3 city1)
         (= (timeTerre city3 city2) 45)
         (route city3 city2)
         (= (timeTerre city3 city4) 96)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 384)
         (route city0 city4)
         (= (timeTerre city4 city0) 384)
         (route city4 city0)
         (= (timeTerre city5 city4) 188)
         (route city5 city4)
         (= (timeTerre city4 city5) 188)
         (route city4 city5)
         (= (timeTerre city4 city1) 83)
         (route city4 city1)
         (= (timeTerre city4 city2) 101)
         (route city4 city2)
         (= (timeTerre city4 city3) 96)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
; person init
         (at person1 city0)
         (at person2 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at plane1 city5)
         (at plane2 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 331 322 366 384 
; Durations (C_G side) : 
; 132 124 169 188 
; Costs : 
; 845 892 609 144 
; Central flights : 
; 0 19 43 83 
; 19 0 45 101 
; 43 45 0 96 
; 83 101 96 0 