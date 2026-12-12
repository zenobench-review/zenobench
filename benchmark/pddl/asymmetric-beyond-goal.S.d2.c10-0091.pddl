(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 plane2 - aircraft
            person1 person2 person3 person4 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 8)
         (= (citythreat city2) 6)
         (= (citythreat city3) 7)
         (= (citythreat city4) 1)
         (= (citythreat city5) 10)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 373)
         (route city0 city1)
         (= (timeTerre city1 city0) 373)
         (route city1 city0)
         (= (timeTerre city6 city1) 176)
         (route city6 city1)
         (= (timeTerre city1 city6) 176)
         (route city1 city6)
         (= (timeTerre city1 city2) 104)
         (route city1 city2)
         (= (timeTerre city1 city3) 103)
         (route city1 city3)
         (= (timeTerre city1 city4) 61)
         (route city1 city4)
         (= (timeTerre city1 city5) 103)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 364)
         (route city0 city2)
         (= (timeTerre city2 city0) 364)
         (route city2 city0)
         (= (timeTerre city6 city2) 170)
         (route city6 city2)
         (= (timeTerre city2 city6) 170)
         (route city2 city6)
         (= (timeTerre city2 city1) 104)
         (route city2 city1)
         (= (timeTerre city2 city3) 14)
         (route city2 city3)
         (= (timeTerre city2 city4) 44)
         (route city2 city4)
         (= (timeTerre city2 city5) 9)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 350)
         (route city0 city3)
         (= (timeTerre city3 city0) 350)
         (route city3 city0)
         (= (timeTerre city6 city3) 156)
         (route city6 city3)
         (= (timeTerre city3 city6) 156)
         (route city3 city6)
         (= (timeTerre city3 city1) 103)
         (route city3 city1)
         (= (timeTerre city3 city2) 14)
         (route city3 city2)
         (= (timeTerre city3 city4) 42)
         (route city3 city4)
         (= (timeTerre city3 city5) 23)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 356)
         (route city0 city4)
         (= (timeTerre city4 city0) 356)
         (route city4 city0)
         (= (timeTerre city6 city4) 157)
         (route city6 city4)
         (= (timeTerre city4 city6) 157)
         (route city4 city6)
         (= (timeTerre city4 city1) 61)
         (route city4 city1)
         (= (timeTerre city4 city2) 44)
         (route city4 city2)
         (= (timeTerre city4 city3) 42)
         (route city4 city3)
         (= (timeTerre city4 city5) 46)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 373)
         (route city0 city5)
         (= (timeTerre city5 city0) 373)
         (route city5 city0)
         (= (timeTerre city6 city5) 179)
         (route city6 city5)
         (= (timeTerre city5 city6) 179)
         (route city5 city6)
         (= (timeTerre city5 city1) 103)
         (route city5 city1)
         (= (timeTerre city5 city2) 9)
         (route city5 city2)
         (= (timeTerre city5 city3) 23)
         (route city5 city3)
         (= (timeTerre city5 city4) 46)
         (route city5 city4)
         
; plane init
         (at plane1 city0)
         (at plane2 city0)
         (libre plane1)
         (libre plane2)
         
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
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 373 364 350 356 373 
; Durations (C_G side) : 
; 176 170 156 157 179 
; Costs : 
; 8 6 7 1 10 
; Central flights : 
; 0 104 103 61 103 
; 104 0 14 44 9 
; 103 14 0 42 23 
; 61 44 42 0 46 
; 103 9 23 46 0 