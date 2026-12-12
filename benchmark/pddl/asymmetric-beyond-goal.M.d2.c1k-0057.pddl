(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 person12 - person
            city0 city1 city2 city3 city4 city5 city6 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 258)
         (= (citythreat city2) 967)
         (= (citythreat city3) 478)
         (= (citythreat city4) 467)
         (= (citythreat city5) 335)
         (= (citythreat city6) 0)
         
; city1
         (= (timeTerre city0 city1) 393)
         (route city0 city1)
         (= (timeTerre city1 city0) 393)
         (route city1 city0)
         (= (timeTerre city6 city1) 193)
         (route city6 city1)
         (= (timeTerre city1 city6) 193)
         (route city1 city6)
         (= (timeTerre city1 city2) 71)
         (route city1 city2)
         (= (timeTerre city1 city3) 65)
         (route city1 city3)
         (= (timeTerre city1 city4) 43)
         (route city1 city4)
         (= (timeTerre city1 city5) 74)
         (route city1 city5)
         
; city2
         (= (timeTerre city0 city2) 324)
         (route city0 city2)
         (= (timeTerre city2 city0) 324)
         (route city2 city0)
         (= (timeTerre city6 city2) 125)
         (route city6 city2)
         (= (timeTerre city2 city6) 125)
         (route city2 city6)
         (= (timeTerre city2 city1) 71)
         (route city2 city1)
         (= (timeTerre city2 city3) 15)
         (route city2 city3)
         (= (timeTerre city2 city4) 28)
         (route city2 city4)
         (= (timeTerre city2 city5) 74)
         (route city2 city5)
         
; city3
         (= (timeTerre city0 city3) 328)
         (route city0 city3)
         (= (timeTerre city3 city0) 328)
         (route city3 city0)
         (= (timeTerre city6 city3) 128)
         (route city6 city3)
         (= (timeTerre city3 city6) 128)
         (route city3 city6)
         (= (timeTerre city3 city1) 65)
         (route city3 city1)
         (= (timeTerre city3 city2) 15)
         (route city3 city2)
         (= (timeTerre city3 city4) 23)
         (route city3 city4)
         (= (timeTerre city3 city5) 84)
         (route city3 city5)
         
; city4
         (= (timeTerre city0 city4) 350)
         (route city0 city4)
         (= (timeTerre city4 city0) 350)
         (route city4 city0)
         (= (timeTerre city6 city4) 151)
         (route city6 city4)
         (= (timeTerre city4 city6) 151)
         (route city4 city6)
         (= (timeTerre city4 city1) 43)
         (route city4 city1)
         (= (timeTerre city4 city2) 28)
         (route city4 city2)
         (= (timeTerre city4 city3) 23)
         (route city4 city3)
         (= (timeTerre city4 city5) 70)
         (route city4 city5)
         
; city5
         (= (timeTerre city0 city5) 376)
         (route city0 city5)
         (= (timeTerre city5 city0) 376)
         (route city5 city0)
         (= (timeTerre city6 city5) 186)
         (route city6 city5)
         (= (timeTerre city5 city6) 186)
         (route city5 city6)
         (= (timeTerre city5 city1) 74)
         (route city5 city1)
         (= (timeTerre city5 city2) 74)
         (route city5 city2)
         (= (timeTerre city5 city3) 84)
         (route city5 city3)
         (= (timeTerre city5 city4) 70)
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
         (at plane1 city6)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 393 324 328 350 376 
; Durations (C_G side) : 
; 193 125 128 151 186 
; Costs : 
; 258 967 478 467 335 
; Central flights : 
; 0 71 65 43 74 
; 71 0 15 28 74 
; 65 15 0 23 84 
; 43 28 23 0 70 
; 74 74 84 70 0 