(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 person12 person13 person14 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 7)
         (= (citythreat city2) 2)
         (= (citythreat city3) 3)
         (= (citythreat city4) 4)
         (= (citythreat city5) 2)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 10)
         (route city0 city1)
         (= (timeTerre city1 city0) 10)
         (route city1 city0)
         (= (timeTerre city6 city1) 20)
         (route city6 city1)
         (= (timeTerre city1 city6) 20)
         (route city1 city6)
         (= (timeTerre city1 city2) 3)
         (route city1 city2)
         (= (timeTerre city1 city3) 1)
         (route city1 city3)
         (= (timeTerre city1 city4) 36)
         (route city1 city4)
         (= (timeTerre city1 city5) 5)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 12)
         (route city0 city2)
         (= (timeTerre city2 city0) 12)
         (route city2 city0)
         (= (timeTerre city6 city2) 21)
         (route city6 city2)
         (= (timeTerre city2 city6) 21)
         (route city2 city6)
         (= (timeTerre city2 city1) 3)
         (route city2 city1)
         (= (timeTerre city2 city3) 4)
         (route city2 city3)
         (= (timeTerre city2 city4) 39)
         (route city2 city4)
         (= (timeTerre city2 city5) 2)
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
         (= (timeTerre city3 city1) 1)
         (route city3 city1)
         (= (timeTerre city3 city2) 4)
         (route city3 city2)
         (= (timeTerre city3 city4) 35)
         (route city3 city4)
         (= (timeTerre city3 city5) 6)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 34)
         (route city0 city4)
         (= (timeTerre city4 city0) 34)
         (route city4 city0)
         (= (timeTerre city6 city4) 39)
         (route city6 city4)
         (= (timeTerre city4 city6) 39)
         (route city4 city6)
         (= (timeTerre city4 city1) 36)
         (route city4 city1)
         (= (timeTerre city4 city2) 39)
         (route city4 city2)
         (= (timeTerre city4 city3) 35)
         (route city4 city3)
         (= (timeTerre city4 city5) 41)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 13)
         (route city0 city5)
         (= (timeTerre city5 city0) 13)
         (route city5 city0)
         (= (timeTerre city6 city5) 22)
         (route city6 city5)
         (= (timeTerre city5 city6) 22)
         (route city5 city6)
         (= (timeTerre city5 city1) 5)
         (route city5 city1)
         (= (timeTerre city5 city2) 2)
         (route city5 city2)
         (= (timeTerre city5 city3) 6)
         (route city5 city3)
         (= (timeTerre city5 city4) 41)
         (route city5 city4)
         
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
         (at person11 city0)
         (at person12 city0)
         (at person13 city0)
         (at person14 city0)
         
)
(:goal (and 
         (at person1 city6)
         (at person2 city6)
         (at person3 city6)
         (at person4 city6)
         (at person5 city6)
         (at person6 city6)
         (at person7 city6)
         (at person8 city6)
         (at person9 city6)
         (at person10 city6)
         (at person11 city6)
         (at person12 city6)
         (at person13 city6)
         (at person14 city6)
         (at plane1 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 10 12 10 34 13 
; Durations (C_G side) : 
; 20 21 20 39 22 
; Costs : 
; 7 2 3 4 2 
; Central flights : 
; 0 3 1 36 5 
; 3 0 4 39 2 
; 1 4 0 35 6 
; 36 39 35 0 41 
; 5 2 6 41 0 