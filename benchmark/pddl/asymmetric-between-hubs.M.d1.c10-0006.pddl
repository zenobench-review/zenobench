(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 2)
         (= (citythreat city2) 2)
         (= (citythreat city3) 4)
         (= (citythreat city4) 3)
         (= (citythreat city5) 7)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 11)
         (route city0 city1)
         (= (timeTerre city1 city0) 11)
         (route city1 city0)
         (= (timeTerre city6 city1) 24)
         (route city6 city1)
         (= (timeTerre city1 city6) 24)
         (route city1 city6)
         (= (timeTerre city1 city2) 15)
         (route city1 city2)
         (= (timeTerre city1 city3) 22)
         (route city1 city3)
         (= (timeTerre city1 city4) 12)
         (route city1 city4)
         (= (timeTerre city1 city5) 21)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 11)
         (route city0 city2)
         (= (timeTerre city2 city0) 11)
         (route city2 city0)
         (= (timeTerre city6 city2) 23)
         (route city6 city2)
         (= (timeTerre city2 city6) 23)
         (route city2 city6)
         (= (timeTerre city2 city1) 15)
         (route city2 city1)
         (= (timeTerre city2 city3) 11)
         (route city2 city3)
         (= (timeTerre city2 city4) 18)
         (route city2 city4)
         (= (timeTerre city2 city5) 12)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 21)
         (route city0 city3)
         (= (timeTerre city3 city0) 21)
         (route city3 city0)
         (= (timeTerre city6 city3) 15)
         (route city6 city3)
         (= (timeTerre city3 city6) 15)
         (route city3 city6)
         (= (timeTerre city3 city1) 22)
         (route city3 city1)
         (= (timeTerre city3 city2) 11)
         (route city3 city2)
         (= (timeTerre city3 city4) 17)
         (route city3 city4)
         (= (timeTerre city3 city5) 2)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 20)
         (route city0 city4)
         (= (timeTerre city4 city0) 20)
         (route city4 city0)
         (= (timeTerre city6 city4) 13)
         (route city6 city4)
         (= (timeTerre city4 city6) 13)
         (route city4 city6)
         (= (timeTerre city4 city1) 12)
         (route city4 city1)
         (= (timeTerre city4 city2) 18)
         (route city4 city2)
         (= (timeTerre city4 city3) 17)
         (route city4 city3)
         (= (timeTerre city4 city5) 15)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 22)
         (route city0 city5)
         (= (timeTerre city5 city0) 22)
         (route city5 city0)
         (= (timeTerre city6 city5) 13)
         (route city6 city5)
         (= (timeTerre city5 city6) 13)
         (route city5 city6)
         (= (timeTerre city5 city1) 21)
         (route city5 city1)
         (= (timeTerre city5 city2) 12)
         (route city5 city2)
         (= (timeTerre city5 city3) 2)
         (route city5 city3)
         (= (timeTerre city5 city4) 15)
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
         (at plane1 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 11 11 21 20 22 
; Durations (C_G side) : 
; 24 23 15 13 13 
; Costs : 
; 2 2 4 3 7 
; Central flights : 
; 0 15 22 12 21 
; 15 0 11 18 12 
; 22 11 0 17 2 
; 12 18 17 0 15 
; 21 12 2 15 0 