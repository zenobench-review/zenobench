(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 - aircraft
            person1 person2 person3 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 811)
         (= (citythreat city2) 651)
         (= (citythreat city3) 939)
         (= (citythreat city4) 936)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 22)
         (route city0 city1)
         (= (timeTerre city1 city0) 22)
         (route city1 city0)
         (= (timeTerre city5 city1) 10)
         (route city5 city1)
         (= (timeTerre city1 city5) 10)
         (route city1 city5)
         (= (timeTerre city1 city2) 4)
         (route city1 city2)
         (= (timeTerre city1 city3) 10)
         (route city1 city3)
         (= (timeTerre city1 city4) 18)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 24)
         (route city0 city2)
         (= (timeTerre city2 city0) 24)
         (route city2 city0)
         (= (timeTerre city5 city2) 12)
         (route city5 city2)
         (= (timeTerre city2 city5) 12)
         (route city2 city5)
         (= (timeTerre city2 city1) 4)
         (route city2 city1)
         (= (timeTerre city2 city3) 13)
         (route city2 city3)
         (= (timeTerre city2 city4) 21)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 13)
         (route city0 city3)
         (= (timeTerre city3 city0) 13)
         (route city3 city0)
         (= (timeTerre city5 city3) 17)
         (route city5 city3)
         (= (timeTerre city3 city5) 17)
         (route city3 city5)
         (= (timeTerre city3 city1) 10)
         (route city3 city1)
         (= (timeTerre city3 city2) 13)
         (route city3 city2)
         (= (timeTerre city3 city4) 8)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 11)
         (route city0 city4)
         (= (timeTerre city4 city0) 11)
         (route city4 city0)
         (= (timeTerre city5 city4) 23)
         (route city5 city4)
         (= (timeTerre city4 city5) 23)
         (route city4 city5)
         (= (timeTerre city4 city1) 18)
         (route city4 city1)
         (= (timeTerre city4 city2) 21)
         (route city4 city2)
         (= (timeTerre city4 city3) 8)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at plane1 city5)
         (at plane2 city5)
         (at plane3 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 22 24 13 11 
; Durations (C_G side) : 
; 10 12 17 23 
; Costs : 
; 811 651 939 936 
; Central flights : 
; 0 4 10 18 
; 4 0 13 21 
; 10 13 0 8 
; 18 21 8 0 