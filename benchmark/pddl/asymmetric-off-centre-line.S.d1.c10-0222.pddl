(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 plane3 plane4 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 5)
         (= (citythreat city2) 4)
         (= (citythreat city3) 9)
         (= (citythreat city4) 5)
         (= (citythreat city5) 9)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 20)
         (route city0 city1)
         (= (timeTerre city1 city0) 20)
         (route city1 city0)
         (= (timeTerre city6 city1) 26)
         (route city6 city1)
         (= (timeTerre city1 city6) 26)
         (route city1 city6)
         (= (timeTerre city1 city2) 37)
         (route city1 city2)
         (= (timeTerre city1 city3) 20)
         (route city1 city3)
         (= (timeTerre city1 city4) 36)
         (route city1 city4)
         (= (timeTerre city1 city5) 28)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 22)
         (route city0 city2)
         (= (timeTerre city2 city0) 22)
         (route city2 city0)
         (= (timeTerre city6 city2) 28)
         (route city6 city2)
         (= (timeTerre city2 city6) 28)
         (route city2 city6)
         (= (timeTerre city2 city1) 37)
         (route city2 city1)
         (= (timeTerre city2 city3) 17)
         (route city2 city3)
         (= (timeTerre city2 city4) 1)
         (route city2 city4)
         (= (timeTerre city2 city5) 9)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 10)
         (route city0 city3)
         (= (timeTerre city3 city0) 10)
         (route city3 city0)
         (= (timeTerre city6 city3) 20)
         (route city6 city3)
         (= (timeTerre city3 city6) 20)
         (route city3 city6)
         (= (timeTerre city3 city1) 20)
         (route city3 city1)
         (= (timeTerre city3 city2) 17)
         (route city3 city2)
         (= (timeTerre city3 city4) 16)
         (route city3 city4)
         (= (timeTerre city3 city5) 8)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 21)
         (route city0 city4)
         (= (timeTerre city4 city0) 21)
         (route city4 city0)
         (= (timeTerre city6 city4) 28)
         (route city6 city4)
         (= (timeTerre city4 city6) 28)
         (route city4 city6)
         (= (timeTerre city4 city1) 36)
         (route city4 city1)
         (= (timeTerre city4 city2) 1)
         (route city4 city2)
         (= (timeTerre city4 city3) 16)
         (route city4 city3)
         (= (timeTerre city4 city5) 8)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 15)
         (route city0 city5)
         (= (timeTerre city5 city0) 15)
         (route city5 city0)
         (= (timeTerre city6 city5) 23)
         (route city6 city5)
         (= (timeTerre city5 city6) 23)
         (route city5 city6)
         (= (timeTerre city5 city1) 28)
         (route city5 city1)
         (= (timeTerre city5 city2) 9)
         (route city5 city2)
         (= (timeTerre city5 city3) 8)
         (route city5 city3)
         (= (timeTerre city5 city4) 8)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (at plane3 city0)
         (at plane4 city0)
         (libre plane1)
         (libre plane2)
         (libre plane3)
         (libre plane4)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at plane1 city6)
         (at plane2 city6)
         (at plane3 city6)
         (at plane4 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 20 22 10 21 15 
; Durations (C_G side) : 
; 26 28 20 28 23 
; Costs : 
; 5 4 9 5 9 
; Central flights : 
; 0 37 20 36 28 
; 37 0 17 1 9 
; 20 17 0 16 8 
; 36 1 16 0 8 
; 28 9 8 8 0 